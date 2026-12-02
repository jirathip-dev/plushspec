use core::fmt;
use serde::Deserialize;

pub const SUPPORTED_SCHEMA_VERSION: u32 = 1;

#[derive(Deserialize)]
struct VersionHeader {
    schema_version: u32,
}

#[derive(Debug)]
pub enum PlushSpecError {
    UnsupportedSchemaVersion(u32),
    MissingPrimitiveField { id: String, field: &'static str },
    Json(serde_json::Error),
}

impl fmt::Display for PlushSpecError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::UnsupportedSchemaVersion(v) => {
                write!(f, "unsupported schema version: {v}")
            }
            Self::MissingPrimitiveField { id, field } => {
                write!(f, "primitive `{id}` is missing required field `{field}`")
            }
            Self::Json(err) => write!(f, "json decode error: {err}"),
        }
    }
}

impl std::error::Error for PlushSpecError {}

impl From<serde_json::Error> for PlushSpecError {
    fn from(value: serde_json::Error) -> Self {
        Self::Json(value)
    }
}

pub(crate) fn check_schema_version(input: &str) -> Result<(), PlushSpecError> {
    let header: VersionHeader = serde_json::from_str(input)?;
    if header.schema_version != SUPPORTED_SCHEMA_VERSION {
        return Err(PlushSpecError::UnsupportedSchemaVersion(
            header.schema_version,
        ));
    }
    Ok(())
}
