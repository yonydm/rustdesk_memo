//! Memosoft: login with Google through a loopback port, with PKCE (RFC 8252).
//!
//! The browser comes back to 127.0.0.1 on this computer with a one-time code that is useless
//! without the verifier kept here, so a login cannot be completed on another computer, as it
//! could by sending someone the url of the stock flow, which polls the server.

use super::{AuthBody, OidcAuthUrl, OidcSession, LOGIN_ACCOUNT_AUTH, WAITING_ACCOUNT_AUTH};
use crate::{hbbs_http::HbbHttpResponse, lang::translate};
use hbb_common::{
    base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine},
    config::LocalConfig,
    log,
    rand::{rngs::OsRng, RngCore},
    ResultType,
};
use sha2::{Digest, Sha256};
use std::{
    io::{ErrorKind, Read, Write},
    net::{TcpListener, TcpStream},
    time::{Duration, Instant},
};
use url::Url;

pub(super) const OP: &str = "google";

/// Same as the lifetime of the code in the server
const TIMEOUT: Duration = Duration::from_secs(5 * 60);
const ACCEPT_INTERVAL: Duration = Duration::from_millis(150);
/// Browsers open spare connections and send nothing through them
const READ_TIMEOUT: Duration = Duration::from_secs(2);
const MAX_REQUEST: usize = 16 * 1024;

const FAILED: &str = "ms_google_failed_tip";

pub(super) fn auth_task(api_server: &str, id: &str, remember_me: bool, auth_attempt: u64) {
    match login(api_server, id, auth_attempt) {
        Ok(Some(auth_body)) => {
            let mut session = super::OIDC_SESSION.write().unwrap();
            if !session.is_current_auth_attempt(auth_attempt) {
                return;
            }
            if remember_me {
                LocalConfig::set_option("access_token".to_owned(), auth_body.access_token.clone());
                LocalConfig::set_option(
                    "user_info".to_owned(),
                    hbb_common::serde_json::json!({
                        "name": auth_body.user.name,
                        "display_name": auth_body.user.display_name,
                        "avatar": auth_body.user.avatar,
                        "status": auth_body.user.status
                    })
                    .to_string(),
                );
            }
            session.set_state(LOGIN_ACCOUNT_AUTH, "".to_owned());
            session.auth_body = Some(auth_body);
        }
        Ok(None) => {}
        Err(err) => {
            log::error!("Google login failed: {}", err);
            fail(auth_attempt, FAILED);
        }
    }
}

fn fail(auth_attempt: u64, msg: &str) {
    OidcSession::set_state_if_current(auth_attempt, WAITING_ACCOUNT_AUTH, msg.to_owned());
}

/// `None` when it was canceled or the reason was already reported.
fn login(api_server: &str, id: &str, auth_attempt: u64) -> ResultType<Option<AuthBody>> {
    let listener = TcpListener::bind(("127.0.0.1", 0))?;
    listener.set_nonblocking(true)?;
    let port = listener.local_addr()?.port();
    let (verifier, challenge) = pkce();
    let url = Url::parse_with_params(
        &format!("{}/api/google", api_server),
        &[
            ("puerto", port.to_string().as_str()),
            ("desafio", &challenge),
            ("id", id),
        ],
    )?;
    {
        let mut session = super::OIDC_SESSION.write().unwrap();
        if !session.is_current_auth_attempt(auth_attempt) {
            return Ok(None);
        }
        session.set_state(WAITING_ACCOUNT_AUTH, "".to_owned());
        session.code_url = Some(OidcAuthUrl {
            code: "".to_owned(),
            url,
        });
    }

    let begin = Instant::now();
    let callback = loop {
        if !OidcSession::auth_attempt_is_current(auth_attempt) {
            return Ok(None);
        }
        if begin.elapsed() >= TIMEOUT {
            fail(auth_attempt, "ms_google_timeout_tip");
            return Ok(None);
        }
        match listener.accept() {
            Ok((stream, _)) => {
                if let Some(callback) = serve(stream) {
                    break callback;
                }
            }
            Err(err) if err.kind() == ErrorKind::WouldBlock => std::thread::sleep(ACCEPT_INTERVAL),
            Err(err) => return Err(err.into()),
        }
    };
    drop(listener);

    let code = match callback {
        Callback::Code(code) => code,
        Callback::Error(reason) => {
            fail(auth_attempt, reason_message(&reason));
            return Ok(None);
        }
    };
    let body = hbb_common::serde_json::json!({ "code": code, "verificador": verifier }).to_string();
    let resp = crate::post_request_sync(format!("{}/api/google/canje", api_server), body, "")?;
    match HbbHttpResponse::<AuthBody>::parse(&resp)? {
        HbbHttpResponse::Data(auth_body) if auth_body.r#type == "access_token" => {
            Ok(Some(auth_body))
        }
        HbbHttpResponse::Error(err) => {
            fail(auth_attempt, &err);
            Ok(None)
        }
        _ => hbb_common::bail!("Invalid auth response"),
    }
}

/// The verifier and its S256 challenge.
fn pkce() -> (String, String) {
    let mut bytes = [0u8; 32];
    OsRng.fill_bytes(&mut bytes);
    let verifier = URL_SAFE_NO_PAD.encode(bytes);
    let challenge = URL_SAFE_NO_PAD.encode(Sha256::digest(verifier.as_bytes()));
    (verifier, challenge)
}

/// The reasons sent by the server (remoto.google.ts)
fn reason_message(reason: &str) -> &'static str {
    match reason {
        "cancelado" => "ms_google_canceled_tip",
        "cuenta_desactivada" => "ms_google_disabled_tip",
        "sin_cuenta" => "ms_google_no_account_tip",
        _ => FAILED,
    }
}

#[derive(Debug, PartialEq)]
enum Callback {
    Code(String),
    Error(String),
}

fn parse_callback(request: &str) -> Option<Callback> {
    // GET /callback?code=... HTTP/1.1
    let path = request.lines().next()?.split_whitespace().nth(1)?;
    let url = Url::parse("http://127.0.0.1").ok()?.join(path).ok()?;
    if url.path() != "/callback" {
        return None;
    }
    let param = |name: &str| {
        url.query_pairs()
            .find(|(k, v)| k == name && !v.is_empty())
            .map(|(_, v)| v.into_owned())
    };
    Some(match param("code") {
        Some(code) => Callback::Code(code),
        None => Callback::Error(param("error").unwrap_or_default()),
    })
}

/// Answers the browser. `None` if it was asking for something else, such as the favicon.
fn serve(mut stream: TcpStream) -> Option<Callback> {
    stream.set_nonblocking(false).ok()?;
    stream.set_read_timeout(Some(READ_TIMEOUT)).ok()?;
    let mut request = Vec::new();
    let mut buffer = [0u8; 2048];
    while !request.windows(4).any(|w| w == b"\r\n\r\n") && request.len() < MAX_REQUEST {
        match stream.read(&mut buffer) {
            Ok(0) | Err(_) => break,
            Ok(n) => request.extend_from_slice(&buffer[..n]),
        }
    }
    let callback = parse_callback(&String::from_utf8_lossy(&request));
    let (status, html) = match &callback {
        Some(Callback::Code(_)) => ("200 OK", page("ms_google_done_tip", "#f97316")),
        Some(Callback::Error(_)) => ("200 OK", page("ms_google_back_tip", "#e7000b")),
        None => ("404 Not Found", "".to_owned()),
    };
    let response = format!(
        "HTTP/1.1 {}\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: {}\r\n\
         Cache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nConnection: close\r\n\r\n{}",
        status,
        html.len(),
        html
    );
    if let Err(err) = stream.write_all(response.as_bytes()) {
        log::warn!("Failed to answer the browser: {}", err);
    }
    callback
}

fn page(tip: &str, color: &str) -> String {
    format!(
        r#"<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{name}</title><style>
:root{{color-scheme:light dark}}
body{{margin:0;min-height:100vh;display:grid;place-items:center;font-family:"Segoe UI",system-ui,sans-serif;background:#fff;color:#161616}}
@media (prefers-color-scheme:dark){{body{{background:#0d0e10;color:#eee}}p{{color:#a0a0a0}}}}
main{{max-width:380px;padding:24px;border-left:2px solid {color}}}
h1{{font-size:22px;font-weight:600;margin:0 0 8px}}p{{margin:0;line-height:1.5}}
</style></head><body><main><h1>{name}</h1><p>{tip}</p></main></body></html>"#,
        name = crate::get_app_name(),
        tip = translate(tip.to_owned()),
        color = color,
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pkce_challenge_is_s256_of_the_verifier() {
        let (verifier, challenge) = pkce();
        assert_eq!((verifier.len(), challenge.len()), (43, 43));
        assert_eq!(
            challenge,
            URL_SAFE_NO_PAD.encode(Sha256::digest(verifier.as_bytes()))
        );
        assert_ne!(pkce().0, verifier);
    }

    #[test]
    fn reads_the_code_or_the_reason_and_ignores_other_requests() {
        let parse =
            |path: &str| parse_callback(&format!("GET {} HTTP/1.1\r\nHost: x\r\n\r\n", path));
        assert_eq!(
            parse("/callback?code=abc123"),
            Some(Callback::Code("abc123".to_owned()))
        );
        assert_eq!(
            parse("/callback?error=sin%5Fcuenta"),
            Some(Callback::Error("sin_cuenta".to_owned()))
        );
        assert_eq!(parse("/callback"), Some(Callback::Error("".to_owned())));
        assert_eq!(parse("/favicon.ico"), None);
        assert_eq!(parse_callback(""), None);
    }
}
