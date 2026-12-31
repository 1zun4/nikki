use sea_orm_migration::{MigrationTrait, MigratorTrait};

mod m20261231_000001_initial;

/// @agent claude-opus-5-6
pub struct Migrator;

impl MigratorTrait for Migrator {
    fn migrations() -> Vec<Box<dyn MigrationTrait>> {
        vec![Box::new(m20261231_000001_initial::Migration)]
    }
}
