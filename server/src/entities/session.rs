use schemars::JsonSchema;
use sea_orm::entity::prelude::*;
use serde::{Deserialize, Serialize};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[sea_orm::model]
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "session")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub id: Uuid,
    pub account_id: Uuid,
    #[sea_orm(column_type = "Binary(32)")]
    pub digest: Vec<u8>,
    pub kind: SessionKind,
    pub name: String,
    pub created_at: TimeDateTime,
    pub last_used_at: TimeDateTime,
}

/// @agent claude-opus-5-6
#[derive(
    Clone,
    Copy,
    Debug,
    PartialEq,
    Eq,
    EnumIter,
    DeriveActiveEnum,
    Serialize,
    Deserialize,
    JsonSchema,
)]
#[serde(rename_all = "snake_case")]
#[sea_orm(rs_type = "String", db_type = "Enum", enum_name = "session_kind")]
pub enum SessionKind {
    #[sea_orm(string_value = "phone")]
    Phone,
    #[sea_orm(string_value = "browser")]
    Browser,
}

impl ActiveModelBehavior for ActiveModel {}
