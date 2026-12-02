use crate::error::check_schema_version;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum PlushMood {
    Cozy,
    Happy,
    Curious,
    Sleepy,
    Surprised,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PlushPalette {
    pub fur: [f32; 3],
    pub belly: [f32; 3],
    pub inner_ear: [f32; 3],
    pub muzzle: [f32; 3],
    pub paw_pad: [f32; 3],
    pub blush: [f32; 3],
    pub stitch: [f32; 3],
    pub shoe_upper: [f32; 3],
    pub shoe_sole: [f32; 3],
    /// Shoe strap and heel loop. Optional; renderers fall back to `shoe_upper`.
    #[serde(default)]
    pub shoe_accent: Option<[f32; 3]>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PlushProportions {
    pub body_scale: [f32; 3],
    pub head_scale: [f32; 3],
    pub fur_amplitude: f32,
    pub wrap_diffuse: f32,
    pub rim_strength: f32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum EarStyle {
    Leaf,
    Lop,
    Fox,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PlushEars {
    pub style: EarStyle,
    pub anchor: [f32; 3],
    pub radii: [f32; 3],
    pub droop: f32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum TailStyle {
    Kangaroo,
    Pom,
    Fluffy,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PlushTail {
    pub style: TailStyle,
    pub anchor: [f32; 3],
    pub mid: [f32; 3],
    pub tip: [f32; 3],
    pub radii: [f32; 3],
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum FootwearStyle {
    Barefoot,
    ClimbingShoes,
}

#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct PlushAccessories {
    pub footwear: FootwearStyle,
    pub crown_tuft: bool,
    pub heart_muzzle: bool,
    /// 0..=1: chalk dust on the hands. Optional in JSON; defaults to 0.
    #[serde(default)]
    pub chalk_dust: f32,
    /// A chalk bucket on the ground by the right foot. Optional in JSON; defaults to false.
    #[serde(default)]
    pub chalk_bucket: bool,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PlushVoiceProfile {
    pub animalese_pitch_hz: f64,
    pub default_kokoro_voice: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct PlushSkeleton {
    pub pelvis_y: f32,
    pub torso_top_y: f32,
    pub head_y: f32,
    pub shoulder_x: f32,
    pub hip_x: f32,
    pub tail_base_z: f32,
}

#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct PlushGait {
    pub stride_length: f32,
    pub step_height: f32,
    pub hop_bias: f32,
    pub body_bob: f32,
    pub arm_swing: f32,
    pub ear_bounce: f32,
    pub tail_sway: f32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum PrimitiveKind {
    Sphere,
    Ellipsoid,
    RoundBox,
    Capsule,
    RoundCone,
    Cylinder,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PlushPrimitive {
    pub id: String,
    pub kind: PrimitiveKind,
    pub center: Option<[f32; 3]>,
    pub radii: Option<[f32; 3]>,
    pub half_extents: Option<[f32; 3]>,
    pub a: Option<[f32; 3]>,
    pub b: Option<[f32; 3]>,
    pub r: Option<f32>,
    pub r1: Option<f32>,
    pub r2: Option<f32>,
    pub h: Option<f32>,
    pub smin_k: f32,
    pub material: String,
}

impl PlushPrimitive {
    /// Validates that all fields required by `self.kind` are present.
    pub fn validate(&self) -> Result<(), PlushSpecError> {
        let req = |present: bool, field: &'static str| -> Result<(), PlushSpecError> {
            if present {
                Ok(())
            } else {
                Err(PlushSpecError::MissingPrimitiveField {
                    id: self.id.clone(),
                    field,
                })
            }
        };
        match self.kind {
            PrimitiveKind::Sphere => {
                req(self.center.is_some(), "center")?;
                req(self.r.is_some(), "r")
            }
            PrimitiveKind::Ellipsoid => {
                req(self.center.is_some(), "center")?;
                req(self.radii.is_some(), "radii")
            }
            PrimitiveKind::RoundBox => {
                req(self.center.is_some(), "center")?;
                req(self.half_extents.is_some(), "half_extents")?;
                req(self.r.is_some(), "r")
            }
            PrimitiveKind::Capsule => {
                req(self.a.is_some(), "a")?;
                req(self.b.is_some(), "b")?;
                req(self.r.is_some(), "r")
            }
            PrimitiveKind::RoundCone => {
                req(self.a.is_some(), "a")?;
                req(self.b.is_some(), "b")?;
                req(self.r1.is_some(), "r1")?;
                req(self.r2.is_some(), "r2")
            }
            PrimitiveKind::Cylinder => {
                req(self.center.is_some(), "center")?;
                req(self.r.is_some(), "r")?;
                req(self.h.is_some(), "h")
            }
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct PlushSpec {
    pub schema_version: u32,
    pub id: String,
    pub display_name: String,
    pub species: String,
    pub tagline: String,
    pub palette: PlushPalette,
    pub proportions: PlushProportions,
    pub ears: PlushEars,
    pub tail: PlushTail,
    pub accessories: PlushAccessories,
    pub voice: PlushVoiceProfile,
    pub skeleton: PlushSkeleton,
    pub gait: PlushGait,
    #[serde(rename = "shapes")]
    pub primitives: Vec<PlushPrimitive>,
}

impl PlushSpec {
    /// Decodes a `PlushSpec` JSON payload, checking `schema_version` before full decoding and validating primitive fields.
    pub fn from_json_str(input: &str) -> Result<Self, PlushSpecError> {
        check_schema_version(input)?;
        let spec: Self = serde_json::from_str(input)?;
        for primitive in &spec.primitives {
            primitive.validate()?;
        }
        Ok(spec)
    }
}

pub use crate::error::{PlushSpecError, SUPPORTED_SCHEMA_VERSION};
pub use crate::outfit::{OutfitAccessories, OutfitPalette, PlushOutfit};
pub use crate::scene::{
    SceneBackdrop, SceneCameraSpec, SceneLightingSpec, SceneSpec, SceneWaypoint,
};

impl PlushSpec {
    /// The same plush wearing `outfit`: fields the outfit sets win, everything else is the base.
    #[must_use]
    pub fn wearing(&self, outfit: &PlushOutfit) -> Self {
        let mut dressed = self.clone();
        if let Some(footwear) = outfit.accessories.footwear {
            dressed.accessories.footwear = footwear;
        }
        if let Some(chalk_dust) = outfit.accessories.chalk_dust {
            dressed.accessories.chalk_dust = chalk_dust;
        }
        if let Some(chalk_bucket) = outfit.accessories.chalk_bucket {
            dressed.accessories.chalk_bucket = chalk_bucket;
        }
        if let Some(shoe_upper) = outfit.palette.shoe_upper {
            dressed.palette.shoe_upper = shoe_upper;
        }
        if let Some(shoe_sole) = outfit.palette.shoe_sole {
            dressed.palette.shoe_sole = shoe_sole;
        }
        if let Some(shoe_accent) = outfit.palette.shoe_accent {
            dressed.palette.shoe_accent = Some(shoe_accent);
        }
        dressed
    }
}
