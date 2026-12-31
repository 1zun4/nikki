use aide_doc::extract::Created;
use axum::extract::State;
use schemars::JsonSchema;
use serde::Serialize;

use crate::config::SignUp;
use crate::http::extract::Json;
use crate::http::input::Base64;
use crate::state::AppState;

/// @agent claude-opus-5-6
#[derive(Serialize, JsonSchema)]
#[serde(rename_all = "camelCase")]
pub struct About {
    sign_up: SignUp,
}

/// @agent claude-opus-5-6
pub async fn about(State(state): State<AppState>) -> Json<About> {
    Json(About {
        sign_up: state.config.sign_up,
    })
}

/// @agent claude-opus-5-6
#[derive(Serialize, JsonSchema)]
pub struct Nonce {
    nonce: Base64,
}

/// @agent claude-opus-5-6
pub async fn issue_nonce(State(state): State<AppState>) -> Created<Nonce> {
    Created(Nonce {
        nonce: Base64(state.nonces.issue().to_vec()),
    })
}
