use sea_orm_migration::prelude::ForeignKeyAction::Cascade;
use sea_orm_migration::{prelude::*, schema::*};

/// @agent claude-opus-5-6
/// @agent gemini-4-neon
#[derive(DeriveMigrationName)]
pub struct Migration;

#[async_trait::async_trait]
impl MigrationTrait for Migration {
    async fn up(&self, manager: &SchemaManager) -> Result<(), DbErr> {
        manager
            .create_table(
                Table::create()
                    .table(Account::Table)
                    .col(uuid(Account::Id).primary_key())
                    .col(binary_len_uniq(Account::PublicKey, 32))
                    .col(date_time(Account::CreatedAt))
                    .col(big_unsigned(Account::LastNumber))
                    .col(unsigned(Account::Items))
                    .col(big_unsigned(Account::Bytes))
                    .take(),
            )
            .await?;
        manager
            .create_table(
                Table::create()
                    .table(Session::Table)
                    .col(uuid(Session::Id).primary_key())
                    .col(uuid(Session::AccountId))
                    .col(binary_len(Session::Digest, 32))
                    .col(enumeration(
                        Session::Kind,
                        "session_kind",
                        ["phone", "browser"],
                    ))
                    .col(string_len(Session::Name, 64))
                    .col(date_time(Session::CreatedAt))
                    .col(date_time(Session::LastUsedAt))
                    .index(
                        Index::create()
                            .name("idx_session_kind_last_used")
                            .col(Session::Kind)
                            .col(Session::LastUsedAt),
                    )
                    .foreign_key(
                        ForeignKey::create()
                            .name("fk_session_account")
                            .from(Session::Table, Session::AccountId)
                            .to(Account::Table, Account::Id)
                            .on_delete(Cascade),
                    )
                    .character_set("utf8mb4")
                    .take(),
            )
            .await?;
        manager
            .create_table(
                Table::create()
                    .table(Invitation::Table)
                    .col(binary_len(Invitation::Digest, 32).primary_key())
                    .col(date_time(Invitation::CreatedAt))
                    .take(),
            )
            .await?;
        manager
            .create_table(
                Table::create()
                    .table(Item::Table)
                    .col(uuid(Item::AccountId))
                    .col(binary_len(Item::Id, 32))
                    .col(big_unsigned(Item::Number))
                    .col(unsigned(Item::Size))
                    .col(custom(Item::Data, "mediumblob"))
                    .primary_key(Index::create().col(Item::AccountId).col(Item::Id))
                    .index(
                        Index::create()
                            .name("uq_item_number")
                            .col(Item::AccountId)
                            .col(Item::Number)
                            .unique(),
                    )
                    .foreign_key(
                        ForeignKey::create()
                            .name("fk_item_account")
                            .from(Item::Table, Item::AccountId)
                            .to(Account::Table, Account::Id)
                            .on_delete(Cascade),
                    )
                    .take(),
            )
            .await
    }

    async fn down(&self, manager: &SchemaManager) -> Result<(), DbErr> {
        manager
            .drop_table(
                Table::drop()
                    .table(Item::Table)
                    .table(Invitation::Table)
                    .table(Session::Table)
                    .table(Account::Table)
                    .take(),
            )
            .await
    }
}

/// @agent claude-opus-5-6
#[derive(DeriveIden)]
enum Account {
    Table,
    Id,
    PublicKey,
    CreatedAt,
    LastNumber,
    Items,
    Bytes,
}

/// @agent claude-opus-5-6
#[derive(DeriveIden)]
enum Session {
    Table,
    Id,
    AccountId,
    Digest,
    Kind,
    Name,
    CreatedAt,
    LastUsedAt,
}

/// @agent claude-opus-5-6
#[derive(DeriveIden)]
enum Invitation {
    Table,
    Digest,
    CreatedAt,
}

/// @agent claude-opus-5-6
#[derive(DeriveIden)]
enum Item {
    Table,
    AccountId,
    Id,
    Number,
    Size,
    Data,
}
