use data_encoding::BASE32_NOPAD;
use rand::random;
use sea_orm::ActiveValue::Set;
use sea_orm::{ConnectionTrait, DbErr, EntityTrait};
use sha2::{Digest, Sha256};

use crate::entities::invitation;
use crate::http::now_utc;

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
pub async fn create<C: ConnectionTrait>(db: &C) -> Result<String, DbErr> {
    let code = BASE32_NOPAD.encode(&random::<[u8; 15]>());
    invitation::Entity::insert(invitation::ActiveModel {
        digest: Set(digest(&code)),
        created_at: Set(now_utc()),
    })
    .exec_without_returning(db)
    .await?;
    Ok(code)
}

/// @agent claude-opus-5-6
pub async fn redeem<C: ConnectionTrait>(db: &C, code: &str) -> Result<bool, DbErr> {
    let deleted = invitation::Entity::delete_by_id(digest(code))
        .exec(db)
        .await?;
    Ok(deleted.rows_affected == 1)
}

/// @agent claude-opus-5-6
fn digest(code: &str) -> Vec<u8> {
    let code: String = code.split_whitespace().collect();
    Sha256::digest(code.to_uppercase()).to_vec()
}
