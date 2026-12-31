use sea_orm::entity::prelude::*;

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[sea_orm::model]
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "invitation")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false, column_type = "Binary(32)")]
    pub digest: Vec<u8>,
    pub created_at: TimeDateTime,
}

impl ActiveModelBehavior for ActiveModel {}
