use std::thread::sleep;
use std::time::Duration;

use axum::body::{Body, Bytes};
use axum::http::Method;
use axum::http::header::{AUTHORIZATION, CONTENT_LENGTH};
use curve25519_dalek::Scalar;
use curve25519_dalek::constants::EIGHT_TORSION;
use curve25519_dalek::scalar::clamp_integer;
use data_encoding::BASE64URL_NOPAD;
use ed25519_dalek::{Signature, Signer, SigningKey, Verifier};
use rand::random;
use rstest::rstest;
use serde_json::{Value, json};
use sha2::{Digest, Sha512};

use crate::http::signature::{MAX_NONCES, Nonces, SIGNED_BODY_BYTES, signed_message};
use crate::tests::{ChunkedBody, HOST, Server, proven, request, written};

const REFUSED: (u16, &str) = (401, "unauthorized");

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_signature_opens_the_door_once() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let body = written(&json!({ "name": "Tablet", "kind": "phone" }));
    let nonce = server.nonce().await;
    let message = signed_message(HOST, "POST /sessions", &nonce, body.as_bytes());

    let send = || {
        server.send(proven(
            &key,
            "POST /sessions",
            &nonce,
            &message,
            body.clone(),
        ))
    };

    assert_eq!(send().await.code(), (201, ""));
    assert_eq!(send().await.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[rstest]
#[case::another_host("evil.example.org", "DELETE /account", "")]
#[case::another_port("nikki.example.org:8080", "DELETE /account", "")]
#[case::another_method(HOST, "POST /account", "")]
#[case::another_path(HOST, "DELETE /accounts", "")]
#[case::another_query(HOST, "DELETE /account?all", "")]
#[case::another_body(HOST, "DELETE /account", "{}")]
#[tokio::test]
async fn a_signature_for_something_else_is_refused(
    #[case] host: &str,
    #[case] purpose: &str,
    #[case] body: &str,
) {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let nonce = server.nonce().await;
    let message = signed_message(host, purpose, &nonce, body.as_bytes());

    let answer = server
        .send(proven(
            &key,
            "DELETE /account",
            &nonce,
            &message,
            String::new(),
        ))
        .await;

    assert_eq!(answer.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_signature_for_one_session_does_not_end_another() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let nonce = server.nonce().await;
    let message = signed_message(
        HOST,
        "DELETE /sessions/2f2b0a39-4d24-4a7b-8d3c-0b5c6f7a8b90",
        &nonce,
        b"",
    );

    let answer = server
        .send(proven(
            &key,
            "DELETE /sessions/7c0e1a52-5b1e-4c5d-9f60-1a2b3c4d5e6f",
            &nonce,
            &message,
            String::new(),
        ))
        .await;

    assert_eq!(answer.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_number_the_server_never_gave_out_is_refused() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let nonce = random();
    let message = signed_message(HOST, "DELETE /account", &nonce, b"");

    let answer = server
        .send(proven(
            &key,
            "DELETE /account",
            &nonce,
            &message,
            String::new(),
        ))
        .await;

    assert_eq!(answer.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_wrong_signature_uses_up_its_number() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let nonce = server.nonce().await;
    let message = signed_message(HOST, "DELETE /account", &nonce, b"");

    let forged = proven(&key, "DELETE /account", &nonce, b"other", String::new());
    assert_eq!(server.send(forged).await.code(), REFUSED);

    let right = proven(&key, "DELETE /account", &nonce, &message, String::new());
    assert_eq!(server.send(right).await.code(), REFUSED);
}

/// @agent claude-opus-5-6
#[tokio::test]
async fn a_key_without_an_account_is_named() {
    let server = Server::new().await;
    let stranger = SigningKey::from_bytes(&random());

    for (purpose, body) in [
        ("DELETE /account", Value::Null),
        (
            "POST /sessions",
            json!({ "name": "Phone", "kind": "phone" }),
        ),
    ] {
        let answer = server.signed(&stranger, purpose, &body).await;
        assert_eq!(answer.code(), (404, "unknown_account"));
    }
}

/// @agent claude-opus-5-6
#[rstest]
#[case::nothing(None)]
#[case::a_session("Bearer AAAA")]
#[case::no_fields("Signature ")]
#[case::two_fields("Signature AAAA.AAAA")]
#[case::short_fields("Signature AAAA.AAAA.AAAA")]
#[case::not_base64("Signature ?.?.?")]
#[tokio::test]
async fn a_malformed_signature_is_refused(#[case] authorization: impl Into<Option<&'static str>>) {
    let server = Server::new().await;
    let answer = server
        .send(request(
            Method::DELETE,
            "/account",
            authorization.into().map(str::to_owned),
            Body::empty(),
        ))
        .await;
    assert_eq!(answer.code(), REFUSED);
}

/// @agent gemini-4-neon
#[tokio::test]
async fn trailing_fields_wrong_scheme_and_duplicate_authorization_are_refused() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let body = written(&json!({ "name": "Tablet", "kind": "phone" }));

    let nonce = server.nonce().await;
    let message = signed_message(HOST, "POST /sessions", &nonce, body.as_bytes());
    let fields = [
        BASE64URL_NOPAD.encode(key.verifying_key().as_bytes()),
        BASE64URL_NOPAD.encode(&nonce),
        BASE64URL_NOPAD.encode(&key.sign(&message).to_bytes()),
    ]
    .join(".");

    let trailing = request(
        Method::POST,
        "/sessions",
        Some(format!("Signature {fields}.extra")),
        body.clone(),
    );
    assert_eq!(server.send(trailing).await.code(), REFUSED);

    let wrong_scheme = request(
        Method::POST,
        "/sessions",
        Some(format!("Basic {fields}")),
        body.clone(),
    );
    assert_eq!(server.send(wrong_scheme).await.code(), REFUSED);

    let mut duplicate = request(
        Method::POST,
        "/sessions",
        Some(format!("Signature {fields}")),
        body,
    );
    duplicate
        .headers_mut()
        .append(AUTHORIZATION, "Signature bogus".parse().unwrap());
    assert_eq!(server.send(duplicate).await.code(), REFUSED);
}

/// @agent gemini-4-neon
#[tokio::test]
async fn non_canonical_small_order_and_torsion_keys_are_refused() {
    let server = Server::new().await;
    let body = written(&json!({ "name": "Phone" }));
    let key = SigningKey::from_bytes(&random());

    let mut bad_keys = Vec::new();
    for offset in 0u8..19 {
        for high in [0x7fu8, 0xffu8] {
            let mut bytes = [0xffu8; 32];
            bytes[0] = 0xed + offset;
            bytes[31] = high;
            bad_keys.push(bytes);
        }
    }
    let mut neg_zero_identity = [0u8; 32];
    neg_zero_identity[0] = 1;
    neg_zero_identity[31] = 0x80;
    bad_keys.push(neg_zero_identity);
    let mut neg_zero_order_two = [0xffu8; 32];
    neg_zero_order_two[0] = 0xec;
    bad_keys.push(neg_zero_order_two);
    bad_keys.push(EIGHT_TORSION[0].compress().to_bytes());
    bad_keys.push(
        (key.verifying_key().to_edwards() + EIGHT_TORSION[1])
            .compress()
            .to_bytes(),
    );

    for bad_key in bad_keys {
        let nonce = server.nonce().await;
        let message = signed_message(HOST, "POST /accounts", &nonce, body.as_bytes());
        let fields = [
            BASE64URL_NOPAD.encode(&bad_key),
            BASE64URL_NOPAD.encode(&nonce),
            BASE64URL_NOPAD.encode(&key.sign(&message).to_bytes()),
        ]
        .join(".");
        let answer = server
            .send(request(
                Method::POST,
                "/accounts",
                Some(format!("Signature {fields}")),
                body.clone(),
            ))
            .await;
        assert_eq!(answer.code(), REFUSED);
        assert!(server.state.nonces.take(&nonce));
    }
}

/// @agent gemini-4-neon
#[tokio::test]
async fn signed_bodies_are_capped_and_delete_reads_nothing() {
    let server = Server::new().await;
    let (key, _) = server.account().await;

    let large = written(&json!({ "name": "A".repeat(SIGNED_BODY_BYTES) }));
    assert!(large.len() > SIGNED_BODY_BYTES);
    let nonce = server.nonce().await;
    let message = signed_message(HOST, "POST /accounts", &nonce, large.as_bytes());
    let answer = server
        .send(proven(&key, "POST /accounts", &nonce, &message, large))
        .await;
    assert_eq!(answer.code(), (413, "too_large"));
    assert!(server.state.nonces.take(&nonce));

    let nonce = server.nonce().await;
    let mut claimed = request(
        Method::POST,
        "/accounts",
        Some(format!(
            "Signature {}.{}.{}",
            BASE64URL_NOPAD.encode(key.verifying_key().as_bytes()),
            BASE64URL_NOPAD.encode(&nonce),
            BASE64URL_NOPAD.encode(&[0u8; 64]),
        )),
        Body::empty(),
    );
    claimed.headers_mut().insert(
        CONTENT_LENGTH,
        (SIGNED_BODY_BYTES + 1).to_string().parse().unwrap(),
    );
    assert_eq!(server.send(claimed).await.code(), (413, "too_large"));
    assert!(server.state.nonces.take(&nonce));

    let nonce = server.nonce().await;
    let streamed = request(
        Method::POST,
        "/accounts",
        Some(format!(
            "Signature {}.{}.{}",
            BASE64URL_NOPAD.encode(key.verifying_key().as_bytes()),
            BASE64URL_NOPAD.encode(&nonce),
            BASE64URL_NOPAD.encode(&[0u8; 64]),
        )),
        Body::new(ChunkedBody::new([
            Bytes::from(vec![b'a'; SIGNED_BODY_BYTES]),
            Bytes::from_static(b"b"),
        ])),
    );
    assert_eq!(server.send(streamed).await.code(), (413, "too_large"));

    let nonce = server.nonce().await;
    let message = signed_message(HOST, "DELETE /account", &nonce, b"{}");
    let answer = server
        .send(proven(
            &key,
            "DELETE /account",
            &nonce,
            &message,
            "{}".into(),
        ))
        .await;
    assert_eq!(answer.code(), (413, "too_large"));
    assert!(server.state.nonces.take(&nonce));

    let nonce = server.nonce().await;
    let streamed_delete = request(
        Method::DELETE,
        "/account",
        Some(format!(
            "Signature {}.{}.{}",
            BASE64URL_NOPAD.encode(key.verifying_key().as_bytes()),
            BASE64URL_NOPAD.encode(&nonce),
            BASE64URL_NOPAD.encode(&[0u8; 64]),
        )),
        Body::new(ChunkedBody::new([Bytes::from_static(b"x")])),
    );
    assert_eq!(
        server.send(streamed_delete).await.code(),
        (413, "too_large")
    );
}

/// @agent gemini-4-neon
#[tokio::test]
async fn small_order_commitment_is_refused() {
    let server = Server::new().await;
    let (key, _) = server.account().await;
    let body = written(&json!({ "name": "Tablet", "kind": "phone" }));
    let nonce = server.nonce().await;
    let message = signed_message(HOST, "POST /sessions", &nonce, body.as_bytes());

    let r_bytes = EIGHT_TORSION[0].compress().to_bytes();
    let hash = Sha512::new()
        .chain_update(r_bytes)
        .chain_update(key.verifying_key().as_bytes())
        .chain_update(&message)
        .finalize();
    let k = Scalar::from_bytes_mod_order_wide(&hash.into());
    let scalar_hash = Sha512::digest(key.to_bytes());
    let mut scalar_bytes = [0u8; 32];
    scalar_bytes.copy_from_slice(&scalar_hash[..32]);
    let a = Scalar::from_bytes_mod_order(clamp_integer(scalar_bytes));
    let s = k * a;
    let mut sig_bytes = [0u8; 64];
    sig_bytes[..32].copy_from_slice(&r_bytes);
    sig_bytes[32..].copy_from_slice(s.as_bytes());
    let forged = Signature::from_bytes(&sig_bytes);
    assert!(key.verifying_key().verify(&message, &forged).is_ok());

    let fields = [
        BASE64URL_NOPAD.encode(key.verifying_key().as_bytes()),
        BASE64URL_NOPAD.encode(&nonce),
        BASE64URL_NOPAD.encode(&sig_bytes),
    ]
    .join(".");
    let answer = server
        .send(request(
            Method::POST,
            "/sessions",
            Some(format!("Signature {fields}")),
            body,
        ))
        .await;
    assert_eq!(answer.code(), REFUSED);
}

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[test]
fn a_number_expires_and_the_cache_stays_bounded() {
    let nonces = Nonces::with(16, Duration::from_millis(60));
    let (soon, late) = (nonces.issue(), nonces.issue());
    assert!(nonces.take(&soon));
    assert!(!nonces.take(&soon));
    sleep(Duration::from_millis(90));
    assert!(!nonces.take(&late));

    let small = Nonces::with(16, Duration::from_secs(60));
    let mut last = [0u8; 32];
    for _ in 0..200 {
        last = small.issue();
    }
    small.count();
    assert!(small.take(&last));

    let bounded = Nonces::default();
    for _ in 0..300_000 {
        bounded.issue();
    }
    assert!(bounded.count() <= MAX_NONCES);
}
