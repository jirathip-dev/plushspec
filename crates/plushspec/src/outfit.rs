use crate::error::{PlushSpecError, check_schema_version};
use crate::types::FootwearStyle;
use serde::{Deserialize, Serialize};

/// Extras an outfit may set. Every field is optional; unknown keys are refused.
#[derive(Debug, Clone, Copy, PartialEq, Default, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct OutfitAccessories {
    pub footwear: Option<FootwearStyle>,
    pub chalk_dust: Option<f32>,
    pub chalk_bucket: Option<bool>,
}

/// Colours an outfit may set: only the shoe colours.
#[derive(Debug, Clone, Copy, PartialEq, Default, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct OutfitPalette {
    pub shoe_upper: Option<[f32; 3]>,
    pub shoe_sole: Option<[f32; 3]>,
    pub shoe_accent: Option<[f32; 3]>,
}

/// Wearable extras for any plush that never touch its body, face, skeleton, gait or voice.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PlushOutfit {
    pub schema_version: u32,
    pub id: String,
    pub display_name: String,
    pub accessories: OutfitAccessories,
    pub palette: OutfitPalette,
}

impl PlushOutfit {
    /// Decodes an outfit, checking `schema_version` first and refusing any key an outfit may not set.
    pub fn from_json_str(input: &str) -> Result<Self, PlushSpecError> {
        check_schema_version(input)?;
        Ok(serde_json::from_str(input)?)
    }
}
