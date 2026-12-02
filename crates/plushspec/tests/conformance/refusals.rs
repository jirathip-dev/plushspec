use super::{load_neutral_plush, spec_root};
use plushspec::{FootwearStyle, PlushOutfit, PlushSpec, PlushSpecError};
use std::error::Error;
use std::fs;

fn neutral_outfit_raw() -> Result<String, Box<dyn Error>> {
    Ok(fs::read_to_string(
        spec_root().join("fixtures/neutral-outfit.outfit.json"),
    )?)
}

#[test]
fn outfit_sets_only_wearables_and_keeps_the_body() -> Result<(), Box<dyn Error>> {
    let base = load_neutral_plush()?;
    assert!(base.accessories.chalk_dust.abs() < f32::EPSILON);
    assert!(!base.accessories.chalk_bucket);
    assert_eq!(base.palette.shoe_accent, None);

    let outfit = PlushOutfit::from_json_str(&neutral_outfit_raw()?)?;
    let dressed = base.wearing(&outfit);

    assert_eq!(dressed.accessories.footwear, FootwearStyle::ClimbingShoes);
    assert!((dressed.accessories.chalk_dust - 0.4).abs() < f32::EPSILON);
    assert!(dressed.accessories.chalk_bucket);
    assert_eq!(dressed.palette.shoe_accent, Some([0.85, 0.7, 0.5]));
    assert_eq!(dressed.palette.shoe_upper, [0.62, 0.34, 0.22]);
    assert_eq!(dressed.palette.shoe_sole, [0.12, 0.12, 0.13]);

    assert_eq!(dressed.id, base.id);
    assert_eq!(dressed.palette.fur, base.palette.fur);
    assert_eq!(dressed.proportions, base.proportions);
    assert_eq!(dressed.ears, base.ears);
    assert_eq!(dressed.tail, base.tail);
    assert_eq!(dressed.voice, base.voice);
    assert_eq!(dressed.skeleton, base.skeleton);
    assert_eq!(dressed.gait, base.gait);
    assert_eq!(dressed.primitives, base.primitives);
    assert_eq!(dressed.accessories.crown_tuft, base.accessories.crown_tuft);
    assert_eq!(
        dressed.accessories.heart_muzzle,
        base.accessories.heart_muzzle
    );
    assert_eq!(load_neutral_plush()?, base);
    Ok(())
}

#[test]
fn outfit_refuses_body_keys_and_unknown_versions() -> Result<(), Box<dyn Error>> {
    let raw = neutral_outfit_raw()?;
    let with_gait = raw.replace(
        "\"display_name\": \"Trail\",",
        "\"display_name\": \"Trail\", \"gait\": {},",
    );
    assert_ne!(with_gait, raw);
    assert!(PlushOutfit::from_json_str(&with_gait).is_err());

    let with_fur = raw.replace("\"palette\": {", "\"palette\": { \"fur\": [1, 0, 0],");
    assert_ne!(with_fur, raw);
    assert!(PlushOutfit::from_json_str(&with_fur).is_err());

    let bumped = raw.replace("\"schema_version\": 1", "\"schema_version\": 2");
    assert!(matches!(
        PlushOutfit::from_json_str(&bumped),
        Err(PlushSpecError::UnsupportedSchemaVersion(2))
    ));
    Ok(())
}

fn neutral_plush_value() -> Result<serde_json::Value, Box<dyn Error>> {
    let raw = fs::read_to_string(spec_root().join("fixtures/neutral-plush.plush.json"))?;
    Ok(serde_json::from_str(&raw)?)
}

fn shape_mut<'a>(
    plush: &'a mut serde_json::Value,
    id: &str,
) -> Option<&'a mut serde_json::Map<String, serde_json::Value>> {
    plush
        .get_mut("shapes")?
        .as_array_mut()?
        .iter_mut()
        .find(|s| s.get("id").and_then(serde_json::Value::as_str) == Some(id))?
        .as_object_mut()
}

#[test]
fn missing_kind_field_wrong_length_and_negative_version_are_refused() -> Result<(), Box<dyn Error>>
{
    let mut missing = neutral_plush_value()?;
    shape_mut(&mut missing, "head_ellipsoid")
        .ok_or("no head_ellipsoid")?
        .remove("radii");
    let err = PlushSpec::from_json_str(&missing.to_string());
    assert!(
        matches!(
            &err,
            Err(PlushSpecError::MissingPrimitiveField { id, field })
                if id == "head_ellipsoid" && *field == "radii"
        ),
        "got {err:?}"
    );

    let mut short = neutral_plush_value()?;
    shape_mut(&mut short, "snout_sphere")
        .ok_or("no snout_sphere")?
        .insert("center".into(), serde_json::json!([0.0, 0.15]));
    assert!(matches!(
        PlushSpec::from_json_str(&short.to_string()),
        Err(PlushSpecError::Json(_))
    ));

    let mut negative = neutral_plush_value()?;
    negative
        .as_object_mut()
        .ok_or("plush is not an object")?
        .insert("schema_version".into(), serde_json::json!(-1));
    assert!(matches!(
        PlushSpec::from_json_str(&negative.to_string()),
        Err(PlushSpecError::Json(_))
    ));
    Ok(())
}
