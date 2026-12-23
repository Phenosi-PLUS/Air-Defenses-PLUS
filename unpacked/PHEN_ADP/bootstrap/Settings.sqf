//MOD SETINGS / Settings.sqf
    // CBA settings for Air Defenses PLUS 
    // EVERY SETINGS is server forced, kepp that in mind
// except PHEN_ADP_debug, that one is client-side

[
    "PHEN_ADP_enabled",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_Enabled", localize "STR_PHEN_ADP_Enabled_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_General"],
    true,
    1,
    {},
    true
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_defaultModeGun",
    "LIST",
    [localize "STR_PHEN_ADP_DefaultModeGun", localize "STR_PHEN_ADP_DefaultModeGun_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_General"],
    [[0,1,2,3], PHEN_ADP_MODE_NAMES, 2],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_defaultModeMissile",
    "LIST",
    [localize "STR_PHEN_ADP_DefaultModeMissile", localize "STR_PHEN_ADP_DefaultModeMissile_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_General"],
    [[0,1,2,3], PHEN_ADP_MODE_NAMES, 3],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_pauseWhenCrewed",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_PauseWhenCrewed", localize "STR_PHEN_ADP_PauseWhenCrewed_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_General"],
    true,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_friendlyFire",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_FriendlyFire", localize "STR_PHEN_ADP_FriendlyFire_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_General"],
    false,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_extraClasses",
    "EDITBOX",
    [localize "STR_PHEN_ADP_ExtraClasses", localize "STR_PHEN_ADP_ExtraClasses_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_General"],
    "[]",
    1,
    {},
    true
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_trackBallistic",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_TrackBallistic", localize "STR_PHEN_ADP_TrackBallistic_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Threats"],
    true,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_trackSubmunition",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_TrackSubmunition", localize "STR_PHEN_ADP_TrackSubmunition_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Threats"],
    true,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_trackMissile",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_TrackMissile", localize "STR_PHEN_ADP_TrackMissile_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Threats"],
    true,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_trackRocket",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_TrackRocket", localize "STR_PHEN_ADP_TrackRocket_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Threats"],
    true,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_trackBombs",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_TrackBombs", localize "STR_PHEN_ADP_TrackBombs_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Threats"],
    true,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_trackDrones",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_TrackDrones", localize "STR_PHEN_ADP_TrackDrones_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Threats"],
    true,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_cinematicTargets",
    "EDITBOX",
    [localize "STR_PHEN_ADP_CinematicTargets", localize "STR_PHEN_ADP_CinematicTargets_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Threats"],
    '["OPTRE_HEV", "DMNS_SOEIV", "TKE_Drop_Pod_Base", "TCP_Pod_01"]',
    1,
    {},
    true
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_cinematicMinHeight",
    "SLIDER",
    [localize "STR_PHEN_ADP_CinematicMinHeight", localize "STR_PHEN_ADP_CinematicMinHeight_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Threats"],
    [25, 1000, 300, 0],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_rangeMultiplier",
    "SLIDER",
    [localize "STR_PHEN_ADP_RangeMultiplier", localize "STR_PHEN_ADP_RangeMultiplier_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Tuning"],
    [0.25, 2, 1, 2],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_accuracy",
    "SLIDER",
    [localize "STR_PHEN_ADP_Accuracy", localize "STR_PHEN_ADP_Accuracy_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Tuning"],
    [0, 1, 0.85, 2, true],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_minAngle",
    "SLIDER",
    [localize "STR_PHEN_ADP_MinAngle", localize "STR_PHEN_ADP_MinAngle_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Tuning"],
    [0, 45, 3, 0],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_minHeight",
    "SLIDER",
    [localize "STR_PHEN_ADP_MinHeight", localize "STR_PHEN_ADP_MinHeight_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Tuning"],
    [0, 500, 25, 0],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_alarmEnabled",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_AlarmEnabled", localize "STR_PHEN_ADP_AlarmEnabled_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Alarm"],
    true,
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_alarmCooldown",
    "TIME",
    [localize "STR_PHEN_ADP_AlarmCooldown", localize "STR_PHEN_ADP_AlarmCooldown_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Alarm"],
    [0, 360, 15],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_alarmVolume",
    "SLIDER",
    [localize "STR_PHEN_ADP_AlarmVolume", localize "STR_PHEN_ADP_AlarmVolume_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Alarm"],
    [0, 3, 1, 2],
    0,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_alarmSound_BLUFOR",
    "LIST",
    [localize "STR_PHEN_ADP_AlarmSound_BLUFOR", localize "STR_PHEN_ADP_AlarmSound_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Alarm"],
    [PHEN_ADP_ALARM_CLASSES, PHEN_ADP_ALARM_NAMES, (PHEN_ADP_ALARM_CLASSES find "PHEN_ADP_Alarm_CRAM") max 0],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_alarmSound_OPFOR",
    "LIST",
    [localize "STR_PHEN_ADP_AlarmSound_OPFOR", localize "STR_PHEN_ADP_AlarmSound_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Alarm"],
    [PHEN_ADP_ALARM_CLASSES, PHEN_ADP_ALARM_NAMES, (PHEN_ADP_ALARM_CLASSES find "PHEN_ADP_Alarm_S40") max 0],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_alarmSound_INDFOR",
    "LIST",
    [localize "STR_PHEN_ADP_AlarmSound_INDFOR", localize "STR_PHEN_ADP_AlarmSound_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Alarm"],
    [PHEN_ADP_ALARM_CLASSES, PHEN_ADP_ALARM_NAMES, (PHEN_ADP_ALARM_CLASSES find "PHEN_ADP_Alarm_E57") max 0],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_alarmSound_CIV",
    "LIST",
    [localize "STR_PHEN_ADP_AlarmSound_CIV", localize "STR_PHEN_ADP_AlarmSound_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Alarm"],
    [PHEN_ADP_ALARM_CLASSES, PHEN_ADP_ALARM_NAMES, (PHEN_ADP_ALARM_CLASSES find "PHEN_ADP_Alarm_Thunderbolt") max 0],
    1,
    {}
] call CBA_fnc_addSetting;

[
    "PHEN_ADP_scrollActions",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_ScrollActions", localize "STR_PHEN_ADP_ScrollActions_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Interface"],
    true,
    1,
    {},
    true
] call CBA_fnc_addSetting;

//ONLY clientside setting
[
    "PHEN_ADP_debug",
    "CHECKBOX",
    [localize "STR_PHEN_ADP_Debug", localize "STR_PHEN_ADP_Debug_Desc"],
    ["Air Defenses PLUS", localize "STR_PHEN_ADP_Cat_Interface"],
    false,
    0,
    {
        if (isNil "PHEN_ADP_fnc_debugStart") exitWith {};
        if (_this) then { call PHEN_ADP_fnc_debugStart } else { call PHEN_ADP_fnc_debugStop };
    }
] call CBA_fnc_addSetting;
