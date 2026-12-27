//functions

PHEN_ADP_fnc_resolveIcon = {
    params [["_icon", "", [""]]];

    private _isProcedural = (_icon select [0,1]) isEqualTo "#";
    private _isShorthand = _icon isNotEqualTo "" && {!_isProcedural} && {!("\" in _icon)};
    if (_isShorthand) then {
        _icon = getText (configFile >> "CfgVehicleIcons" >> _icon);
        _isProcedural = (_icon select [0,1]) isEqualTo "#";
    };

    if (_icon isEqualTo "" || {_isProcedural}) exitWith {PHEN_ADP_ICON};

    _icon
}; // map icon for classname, falls back to PHEN_ADP_ICON when config fails


// air defense classname checker
PHEN_ADP_fnc_getConfigSetup = {
    params [["_type", "", [""]]];

    private _cached = PHEN_ADP_configSetupCache get _type;
    if (!isNil "_cached") exitWith {_cached};

    private _cfg = configFile >> "CfgVehicles" >> _type;
    private _turret = _cfg >> "Turrets" >> "MainTurret";

    private _weapon = "";
    private _magazine = "";
    if (isClass _turret) then {
        private _weapons = getArray (_turret >> "weapons");
        private _magazines = getArray (_turret >> "magazines");
        if (count _weapons > 0) then {_weapon = _weapons select 0};
        if (count _magazines > 0) then {_magazine = _magazines select 0};
    };

    private _ammo = "";
    if (_magazine isNotEqualTo "") then {
        _ammo = getText (configFile >> "CfgMagazines" >> _magazine >> "ammo");
    };

    private _muzzleSpeed = getNumber (configFile >> "CfgMagazines" >> _magazine >> "initSpeed");
    if (_muzzleSpeed <= 0) then {_muzzleSpeed = 900};

    private _weaponCfg = configFile >> "CfgWeapons" >> _weapon;
    private _maxRange = getNumber (_weaponCfg >> "maxRange");
    private _minRange = getNumber (_weaponCfg >> "minRange");

    private _isMissile = false;
    if (_ammo isNotEqualTo "") then {
        _isMissile = _ammo isKindOf ["MissileCore", configFile >> "CfgAmmo"];
    };

    private _derivedRange = 2800;
    if (_isMissile) then {_derivedRange = (_maxRange * 0.85) max 1500};

    private _mode = "gun";
    if (_isMissile) then {_mode = "missile"};

    private _icon = getText (_cfg >> "icon");

    private _configSetup = createHashMapFromArray [
        ["enabled", true],
        ["mode", _mode],
        ["range", _derivedRange],
        ["needsAiming", _minRange >= 500],
        ["shotDelay", 2],
        ["fuzeRadius", 12],
        ["interceptAmmo", ""],
        ["clusterAmmo", ""],
        ["clusterCount", 4],
        ["muzzleSpeed", _muzzleSpeed],
        ["weapon", _weapon],
        ["ammo", _ammo],
        ["icon", _icon]
    ];

    private _block = _cfg >> "PHEN_ADP";
    if (isClass _block) then {
        if (isNumber (_block >> "enabled")) then {_configSetup set ["enabled", (getNumber (_block >> "enabled")) > 0]};
        if (isText (_block >> "mode")) then {_configSetup set ["mode", getText (_block >> "mode")]};
        if (isNumber (_block >> "range")) then {_configSetup set ["range", getNumber (_block >> "range")]};
        if (isNumber (_block >> "needsAiming")) then {_configSetup set ["needsAiming", (getNumber (_block >> "needsAiming")) > 0]};
        if (isNumber (_block >> "shotDelay")) then {_configSetup set ["shotDelay", getNumber (_block >> "shotDelay")]};
        if (isNumber (_block >> "fuzeRadius")) then {_configSetup set ["fuzeRadius", getNumber (_block >> "fuzeRadius")]};
        if (isText (_block >> "icon")) then {_configSetup set ["icon", getText (_block >> "icon")]};
        _swapAmmo = (getText (_block >> "interceptAmmo"));
        if ((_swapAmmo isNotEqualTo "") && { (isClass (configFile >> "CfgAmmo" >> _swapAmmo)) }) then { _configSetup set ["interceptAmmo", _swapAmmo] };
        _ClusterBoom = (getText (_block >> "clusterAmmo"));
        if ((_ClusterBoom isNotEqualTo "") && { (isClass (configFile >> "CfgAmmo" >> _ClusterBoom)) }) then { _configSetup set ["clusterAmmo", _ClusterBoom] };
        if (isNumber (_block >> "clusterCount")) then { _configSetup set ["clusterCount", ((floor (getNumber (_block >> "clusterCount"))) max 1)] };
    } else {
        private _extra = PHEN_ADP_extraClassList findIf {_type isKindOf _x};
        if (_extra isEqualTo -1) then {_configSetup set ["enabled", false]};
    };

    _configSetup set ["icon", (_configSetup get "icon") call PHEN_ADP_fnc_resolveIcon];

    PHEN_ADP_configSetupCache set [_type, _configSetup];
    _configSetup
};

//threat categories, number is what PHEN_ADP_fnc_classifyAmmo caches per ammoclassname
PHEN_ADP_CAT_IGNORE = 0;
PHEN_ADP_CAT_BALLISTIC = 1;  // ShellCore + SubmunitionCore, artillery and mortar
PHEN_ADP_CAT_SUB = 2;     //rocket arty, whatever a 'RocketPods' weapon returns in XEH_preStart
PHEN_ADP_CAT_MISSILE = 3;   // MissileCore, cruise and AT
PHEN_ADP_CAT_ROCKET = 4;  // RocketCore, rocket artillery and RPGs
PHEN_ADP_CAT_DRONE = 5;      // not ammo, comes in through the Air class eventhandler
PHEN_ADP_CAT_BOMB = 6;    // BombCore, dumb and guided bombs
PHEN_ADP_CAT_CINEMATIC = 7;  // never killed, only shot at for the ''cinematic effect' (list in the Cinematic Targets setting)

//[cat, eden property, label, server-wide toggle] per ignorable type, Attributes.hpp has one checkbox per row
PHEN_ADP_THREAT_TYPES = [
    [PHEN_ADP_CAT_BALLISTIC, "PHEN_ADP_edenBallistic", "STR_PHEN_ADP_TrackBallistic", { PHEN_ADP_trackBallistic }],
    [PHEN_ADP_CAT_SUB, "PHEN_ADP_edenSubmunition", "STR_PHEN_ADP_TrackSubmunition", { PHEN_ADP_trackSubmunition }],
    [PHEN_ADP_CAT_MISSILE, "PHEN_ADP_edenMissile", "STR_PHEN_ADP_TrackMissile", { PHEN_ADP_trackMissile }],
    [PHEN_ADP_CAT_ROCKET, "PHEN_ADP_edenRocket", "STR_PHEN_ADP_TrackRocket", { PHEN_ADP_trackRocket }],
    [PHEN_ADP_CAT_BOMB, "PHEN_ADP_edenBombs", "STR_PHEN_ADP_TrackBombs", { PHEN_ADP_trackBombs }],
    [PHEN_ADP_CAT_DRONE, "PHEN_ADP_edenDrones", "STR_PHEN_ADP_TrackDrones", { PHEN_ADP_trackDrones }],
    [PHEN_ADP_CAT_CINEMATIC, "PHEN_ADP_edenCinematic", "STR_PHEN_ADP_ShootCinematic", { ((PHEN_ADP_cinematicVehicles isNotEqualTo []) || { (PHEN_ADP_cinematicAmmo isNotEqualTo []) }) }]
];

// sorts an ammo classname into a PHEN_ADP_CAT_ category and caches it
// ONLY once per classname per session
PHEN_ADP_fnc_classifyAmmo = {
    params [["_ammo", "", [""]]];

    private _cached = PHEN_ADP_ammoCache get _ammo;
    if (!isNil "_cached") exitWith {_cached};

    private _root = configFile >> "CfgAmmo";
    private _cat = PHEN_ADP_CAT_IGNORE;

    private _blacklisted = PHEN_ADP_AMMO_BLACKLIST findIf {_ammo isKindOf [_x, _root]};
    private _isCinematicAmmo = ((PHEN_ADP_cinematicAmmo findIf { (_ammo isKindOf [_x, _root]) }) isNotEqualTo -1);
    _rocketArty = (uiNamespace getVariable ["PHEN_ADP_rocketArtyAmmo", ["R_230mm_HE", "R_230mm_fly"]]);
    _isRocketArty = ((_rocketArty findIf { (_ammo isKindOf [_x, _root]) }) isNotEqualTo -1);
    if (_blacklisted isEqualTo -1) then {
        switch (true) do {
            case (_isCinematicAmmo): { _cat = PHEN_ADP_CAT_CINEMATIC };
            case (_ammo isKindOf ["MissileCore", _root]): {_cat = PHEN_ADP_CAT_MISSILE};
            case (_isRocketArty): { _cat = PHEN_ADP_CAT_SUB };
            case (_ammo isKindOf ["SubmunitionCore", _root]): { _cat = PHEN_ADP_CAT_BALLISTIC };
            case (_ammo isKindOf ["ShellCore", _root]): {_cat = PHEN_ADP_CAT_BALLISTIC};
            case (_ammo isKindOf ["RocketCore", _root]): {_cat = PHEN_ADP_CAT_ROCKET};
            case (_ammo isKindOf ["BombCore", _root]): { _cat = PHEN_ADP_CAT_BOMB };
            default {};
        };
    };

    PHEN_ADP_ammoCache set [_ammo, _cat];
    _cat
};

// tank rounds and RPGs share artillery base classes, the ARc is the only difference
// artilleryLock covers every base-game shell and artillery rocket, inherited by mods too
PHEN_ADP_fnc_isArcing = {
    params [["_projectile", objNull, [objNull]]];

    if (isNull _projectile) exitWith {false};

    private _ammo = typeOf _projectile;
    private _lock = PHEN_ADP_arcCache get _ammo;
    if (isNil "_lock") then {
        _lock = (getNumber (configFile >> "CfgAmmo" >> _ammo >> "artilleryLock")) > 0;
        PHEN_ADP_arcCache set [_ammo, _lock];
    };
    if (_lock) exitWith {true};

    //ANGLE and not climb rate, a sabot at 1550m/s climbs 5m/s with a fifth of a degree
    //15 degrees, a tank round needs about 2 and a mortar never goes under 45
    private _velocity = velocity _projectile;
    private _speed = vectorMagnitude _velocity;
    _speed > 1 && {(asin ((_velocity select 2) / _speed)) >= 15}
};

PHEN_ADP_fnc_edenValue = {
    params [["_turret", objNull, [objNull]], ["_property", "", [""]], ["_fallback", true]];

    private _value = (_turret getVariable _property);
    if (!isNil "_value") exitWith { _value };

    private _default = (configFile >> "Cfg3DEN" >> "Object" >> "AttributeCategories" >> "PHEN_ADP" >> "Attributes" >> _property >> "defaultValue");
    //return
    if (isText _default) then {
        (_turret call (compile (getText _default)))
    } else {
        if (isNumber _default) then { (getNumber _default) } else { _fallback }
    };
};

// server ON/OFF switch registering
PHEN_ADP_fnc_registerTurret = {
    params [["_turret", objNull, [objNull]]];

    if (!isServer) exitWith {};
    if (isNull _turret) exitWith {};
    if (!PHEN_ADP_enabled) exitWith {};
    if (_turret in PHEN_ADP_batteries) exitWith {};

    private _configSetup = (typeOf _turret) call PHEN_ADP_fnc_getConfigSetup;
    if !(_configSetup getOrDefault ["enabled", false]) exitWith {};

    private _startMode = ([_turret, "PHEN_ADP_edenMode", -1] call PHEN_ADP_fnc_edenValue);
    if (_startMode < 0) then {
        _startMode = PHEN_ADP_defaultModeGun;
        if ((_configSetup getOrDefault ["mode", "gun"]) isEqualTo "missile") then {_startMode = PHEN_ADP_defaultModeMissile};
    };
    if !([_turret, "PHEN_ADP_edenOn", true] call PHEN_ADP_fnc_edenValue) then { _startMode = 0 };
    _alarmOn = ([_turret, "PHEN_ADP_edenAlarm", true] call PHEN_ADP_fnc_edenValue);
    _ignore = [];
    {
        if !([_turret, (_x select 1), true] call PHEN_ADP_fnc_edenValue) then { _ignore pushBack (_x select 0) };
    } forEach PHEN_ADP_THREAT_TYPES;

    _turret setVariable ["PHEN_ADP_registered", true, true];
    _turret setVariable ["PHEN_ADP_mode", _startMode, true];
    _turret setVariable ["PHEN_ADP_alarm", _alarmOn, true];
    _turret setVariable ["PHEN_ADP_ignore", _ignore, true];
    _turret setVariable ["PHEN_ADP_configSetup", _configSetup];
    _turret setVariable ["PHEN_ADP_busyUntil", 0];
    //BI vehicle respawn module copies EVERY var off the dead turret, engagement included
    _turret setVariable ["PHEN_ADP_engaging", false];
    _turret setVariable ["PHEN_ADP_engageTarget", objNull];
    _turret setVariable ["PHEN_ADP_currentTarget", objNull];
    _turret setVariable ["PHEN_ADP_proxy", objNull];

    _turret setVehicleReportRemoteTargets true;
    _turret setVehicleReportOwnPosition true;

    PHEN_ADP_batteries pushBackUnique _turret;

    _turret addEventHandler ["Killed", {(_this select 0) call PHEN_ADP_fnc_unregisterTurret}];
    _turret addEventHandler ["Deleted", {(_this select 0) call PHEN_ADP_fnc_unregisterTurret}];

    if ((_configSetup getOrDefault ["mode", "gun"]) isEqualTo "missile") then {
        //hand the round that just fired its target
        _turret addEventHandler ["Fired", {
            params ["_turret", "", "", "", "", "", "_projectile"];

            private _target = _turret getVariable ["PHEN_ADP_currentTarget", objNull];
            if (isNull _target) exitWith {};

            _turret setVariable ["PHEN_ADP_currentTarget", objNull];
            _configSetup = (_turret getVariable ["PHEN_ADP_configSetup", createHashMap]);

            //cluster munitions, but really just the OPTRE C9 cluster atm need a compat specifcially for that
            _swapAmmo = (_configSetup getOrDefault ["interceptAmmo", ""]);
            if ((_swapAmmo isNotEqualTo "") && { ((typeOf _projectile) isNotEqualTo _swapAmmo) }) then {
                _posASL = (getPosASL _projectile);
                _dir = (vectorDir _projectile);
                _up = (vectorUp _projectile);
                _velocity = (velocity _projectile);
                deleteVehicle _projectile;

                _projectile = ([_swapAmmo, _posASL, _dir, _up, _velocity, _turret] call PHEN_ADP_fnc_spawnInterceptor);
            };

            [_projectile, _target, _configSetup, _turret] call PHEN_ADP_fnc_guideMissile;
        }];
    } else {
        _turret addEventHandler ["Fired", {
            params ["_turret"];

            private _target = _turret getVariable ["PHEN_ADP_engageTarget", objNull];
            if (isNull _target) exitWith {};

            //cap/exit guard so it doesnt spam call on a 40 round burst
            private _now = CBA_missionTime;
            if (_now < (_turret getVariable ["PHEN_ADP_engageShotAt", 0])) exitWith {};

            private _speed = _turret getVariable ["PHEN_ADP_engageSpeed", 900];
            private _flightTime = ((_target distance _turret) / (_speed max 1)) + 0.6;
            _turret setVariable ["PHEN_ADP_engageShotAt", _now + _flightTime + 0.5];
            [PHEN_ADP_fnc_intercept, [_target, objNull], _flightTime] call CBA_fnc_waitAndExecute;
        }];
    };

    if (PHEN_ADP_projectileEH isEqualTo -1) then {
        PHEN_ADP_projectileEH = addMissionEventHandler ["ProjectileCreated", {_this call PHEN_ADP_fnc_onProjectile}];
    };

    if ((PHEN_ADP_entityEH isEqualTo -1) && { (PHEN_ADP_cinematicVehicles isNotEqualTo []) }) then {
        PHEN_ADP_entityEH = addMissionEventHandler ["EntityCreated", { _this call PHEN_ADP_fnc_onEntity }];
        { [_x] call PHEN_ADP_fnc_watchCinematic } forEach (vehicles select { ([_x] call PHEN_ADP_fnc_isCinematic) });
    };
};

// OPPOSITE of above fnc
PHEN_ADP_fnc_unregisterTurret = {
    params [["_turret", objNull, [objNull]]];

    if (!isServer) exitWith {};

    private _index = PHEN_ADP_batteries find _turret;
    if (_index isNotEqualTo -1) then {PHEN_ADP_batteries deleteAt _index};
    PHEN_ADP_batteries = PHEN_ADP_batteries select {!isNull _x};

    if (!isNull _turret) then {
        _turret setVariable ["PHEN_ADP_registered", false, true];
        private _proxy = _turret getVariable ["PHEN_ADP_proxy", objNull];
        if (!isNull _proxy) then {
            detach _proxy;
            deleteVehicleCrew _proxy;
            deleteVehicle _proxy;
        };
        _turret setVariable ["PHEN_ADP_proxy", objNull];
    };

    if (PHEN_ADP_batteries isNotEqualTo []) exitWith {};

    if (PHEN_ADP_projectileEH isNotEqualTo -1) then {
        removeMissionEventHandler ["ProjectileCreated", PHEN_ADP_projectileEH];
        PHEN_ADP_projectileEH = -1;
    };
    if (PHEN_ADP_entityEH isNotEqualTo -1) then {
        removeMissionEventHandler ["EntityCreated", PHEN_ADP_entityEH];
        PHEN_ADP_entityEH = -1;
    };
    call PHEN_ADP_fnc_stopTracker;
};

//Handle drones
PHEN_ADP_fnc_registerDrone = {
    params [["_craft", objNull, [objNull]]];

    if (!isServer) exitWith {};
    if (!PHEN_ADP_trackDrones) exitWith {};
    if (isNull _craft) exitWith {};
    if !(unitIsUAV _craft) exitWith {};
    if (_craft getVariable ["PHEN_ADP_isProxy", false]) exitWith {};

    _craft addEventHandler ["Engine", {
        params ["_craft", "_running"];
        if (!_running) exitWith {};
        if (!PHEN_ADP_trackDrones) exitWith {};
        _craft setVariable ["PHEN_ADP_droneWait", CBA_missionTime + 90];
        [_craft, PHEN_ADP_CAT_DRONE, side _craft] call PHEN_ADP_fnc_addThreat;
    }];
};

// gate/condi check for ProjectileCreated
PHEN_ADP_fnc_onProjectile = {
    params [["_projectile", objNull, [objNull]]];

    if (PHEN_ADP_batteries isEqualTo []) exitWith {
        if (PHEN_ADP_projectileEH isNotEqualTo -1) then {
            removeMissionEventHandler ["ProjectileCreated", PHEN_ADP_projectileEH];
            PHEN_ADP_projectileEH = -1;
        };
    };

    if (isNull _projectile) exitWith {};

    private _parents = getShotParents _projectile;
    if ((_parents select 0) in PHEN_ADP_batteries) exitWith {}; //friendly turret check

    private _cat = (typeOf _projectile) call PHEN_ADP_fnc_classifyAmmo;
    if (_cat isEqualTo PHEN_ADP_CAT_IGNORE) exitWith {};

    private _wanted = switch (_cat) do {
        case PHEN_ADP_CAT_MISSILE: {PHEN_ADP_trackMissile};
        case PHEN_ADP_CAT_SUB: {PHEN_ADP_trackSubmunition};
        case PHEN_ADP_CAT_BALLISTIC: {PHEN_ADP_trackBallistic};
        case PHEN_ADP_CAT_ROCKET: {PHEN_ADP_trackRocket};
        case PHEN_ADP_CAT_BOMB: { PHEN_ADP_trackBombs };
        case PHEN_ADP_CAT_CINEMATIC: { true };
        default {false};
    };
    if (!_wanted) exitWith {};

    private _isArcing = ((_cat in [PHEN_ADP_CAT_MISSILE, PHEN_ADP_CAT_BOMB, PHEN_ADP_CAT_CINEMATIC]) || { (_projectile call PHEN_ADP_fnc_isArcing) });
    if (!_isArcing) exitWith {}; //a missile moves itself around, so where it is pointed at launch means nothing

    private _side = sideUnknown;
    if (!PHEN_ADP_friendlyFire) then {
        private _instigator = _parents select 1;
        if (isNull _instigator) then {_instigator = _parents select 0};
        if (!isNull _instigator) then {_side = side _instigator};
    };

    _shooter = (_parents select 0);
    if (!isNull _shooter) then { _projectile setVariable ["PHEN_ADP_launchPos", (getPosASL _shooter)] };

    [_projectile, _cat, _side] call PHEN_ADP_fnc_addThreat;
};

//cinematic vehicle check, cached per classname
PHEN_ADP_fnc_isCinematic = {
    params [["_vehicle", objNull, [objNull]]];

    if (isNull _vehicle) exitWith { false };

    private _type = (typeOf _vehicle);
    private _cached = (PHEN_ADP_cinematicCache get _type);
    if (!isNil "_cached") exitWith { _cached };

    private _isCinematic = ((PHEN_ADP_cinematicVehicles findIf { (_type isKindOf _x) }) isNotEqualTo -1);
    PHEN_ADP_cinematicCache set [_type, _isCinematic];
    _isCinematic
};

// gate/condi check for EntityCreated
PHEN_ADP_fnc_onEntity = {
    params [["_entity", objNull, [objNull]]];

    if (PHEN_ADP_batteries isEqualTo []) exitWith {
        if (PHEN_ADP_entityEH isNotEqualTo -1) then {
            removeMissionEventHandler ["EntityCreated", PHEN_ADP_entityEH];
            PHEN_ADP_entityEH = -1;
        };
    };

    _isCinematic = ([_entity] call PHEN_ADP_fnc_isCinematic);
    if (_isCinematic) then { [_entity] call PHEN_ADP_fnc_watchCinematic };
};

//cinematic vehicle onto the watch list, starts the watcher
PHEN_ADP_fnc_watchCinematic = {
    params [["_vehicle", objNull, [objNull]]];

    if (!isServer) exitWith {};
    if (isNull _vehicle) exitWith {};
    if (_vehicle in PHEN_ADP_cinematicWatch) exitWith {};

    PHEN_ADP_cinematicWatch pushBack _vehicle;
    if (PHEN_ADP_cinematicWatcher isNotEqualTo -1) exitWith {};

    PHEN_ADP_cinematicWatcher = [PHEN_ADP_fnc_cinematicTick, 0.5, []] call CBA_fnc_addPerFrameHandler;
};

//runs while a cinematic vehicle and an air defense are both on the map
PHEN_ADP_fnc_cinematicTick = {
    params ["_args", "_handle"];

    PHEN_ADP_cinematicWatch = PHEN_ADP_cinematicWatch select { (alive _x) };

    if ((PHEN_ADP_cinematicWatch isEqualTo []) || { (PHEN_ADP_batteries isEqualTo []) }) exitWith {
        _handle call CBA_fnc_removePerFrameHandler;
        PHEN_ADP_cinematicWatcher = -1;
        PHEN_ADP_cinematicWatch = [];
    };

    {
        _vehicle = _x;
        _live = ((((getPos _vehicle) select 2) > PHEN_ADP_cinematicMinHeight)
            && { (isNull (attachedTo _vehicle)) }
            && { !(_vehicle in PHEN_ADP_threats) });
        if (!_live) then { continue };

        _crew = ((crew _vehicle) select { (alive _x) });
        if (_crew isEqualTo []) then { continue };

        [_vehicle, PHEN_ADP_CAT_CINEMATIC, (side (group (_crew select 0)))] call PHEN_ADP_fnc_addThreat;
    } forEach PHEN_ADP_cinematicWatch;
};

// adds incoming proj to tracking list and start tracker
PHEN_ADP_fnc_addThreat = {
    params [["_threat", objNull, [objNull]], ["_cat", PHEN_ADP_CAT_MISSILE, [0]], ["_side", sideUnknown, [sideUnknown]]];

    if (!isServer) exitWith {};
    if (isNull _threat) exitWith {};
    if (_threat in PHEN_ADP_threats) exitWith {};
    if (count PHEN_ADP_threats >= PHEN_ADP_TRACKER_MAX_THREATS) exitWith {}; //max at once, I doubt anyone goes over that tho..?

    private _inReach = PHEN_ADP_batteries findIf {
        private _configSetup = _x getVariable ["PHEN_ADP_configSetup", createHashMap];
        private _range = (_configSetup getOrDefault ["range", 0]) * PHEN_ADP_rangeMultiplier;
        _takesIt = ((_cat isNotEqualTo PHEN_ADP_CAT_BOMB) || { !(PHEN_ADP_CAT_BOMB in (_x getVariable ["PHEN_ADP_ignore", []])) });
        ((_takesIt) && { ((_x distance2D _threat) < (_range + 3000)) })
    };
    if (_inReach isEqualTo -1) exitWith {};

    _threat setVariable ["PHEN_ADP_cat", _cat];
    _threat setVariable ["PHEN_ADP_side", _side];
    PHEN_ADP_threats pushBack _threat;

    call PHEN_ADP_fnc_startTracker;
};

PHEN_ADP_fnc_startTracker = {
    if (!isServer) exitWith {};
    if (PHEN_ADP_trackerActive) exitWith {};

    PHEN_ADP_trackerActive = true;
    PHEN_ADP_trackerRun = PHEN_ADP_trackerRun + 1;
    [PHEN_ADP_fnc_trackerTick, [PHEN_ADP_trackerRun], PHEN_ADP_TRACKER_DELAY_MIN] call CBA_fnc_waitAndExecute;
};

// OPPOSITE of above, also cleans threat list
PHEN_ADP_fnc_stopTracker = {
    if (!isServer) exitWith {};
    if (!PHEN_ADP_trackerActive) exitWith {};

    PHEN_ADP_trackerActive = false;
    PHEN_ADP_threats = [];

    // running PHEN_ADP_fnc_stopTracker here takes proxies back aswell otherwise leaves a random proxytarget on a shell
    {[_x] call PHEN_ADP_fnc_endEngage} forEach PHEN_ADP_batteries;
};

//shell is gone or out of reach, clear the state and cleanup the proxy
PHEN_ADP_fnc_endEngage = {
    params [["_turret", objNull, [objNull]], ["_pause", true, [true]], ["_engageId", -1, [0]]];

    if (isNull _turret) exitWith {};
    if !(_turret getVariable ["PHEN_ADP_engaging", false]) exitWith {};

    //`_engageId` only lets a callback end the shot it belongs to; using -1 skips we skip that check
    private _current = _turret getVariable ["PHEN_ADP_engageId", 0];
    if (_engageId isNotEqualTo -1 && {_engageId isNotEqualTo _current}) exitWith {};

    _turret setVariable ["PHEN_ADP_engaging", false];
    _turret setVariable ["PHEN_ADP_engageTarget", objNull];

    //`_pause` false leaves the proxy crewed and out there aka when target swapping
    if (!_pause) exitWith {};

    [_turret, _turret getVariable ["PHEN_ADP_proxy", objNull]] call PHEN_ADP_fnc_pauseProxy;
};

PHEN_ADP_fnc_tooLow = {
    params [["_turret", objNull, [objNull]], ["_threat", objNull, [objNull]]];

    private _threatPos = (getPosASL _threat);
    if (((ASLToAGL _threatPos) select 2) < PHEN_ADP_minHeight) exitWith { true };
    if (PHEN_ADP_minAngle <= 0) exitWith { false };

    private _toThreat = (_threatPos vectorDiff (getPosASL _turret));
    ((asin ((_toThreat select 2) / ((vectorMagnitude _toThreat) max 1))) < PHEN_ADP_minAngle)
};

PHEN_ADP_fnc_threatsNear = {
    params [["_turret", objNull, [objNull]], ["_center", objNull, [objNull]], ["_radius", 0, [0]]];

    private _now = CBA_missionTime;
    private _turretSide = side _turret;
    _ignored = (_turret getVariable ["PHEN_ADP_ignore", []]);

    PHEN_ADP_threats select {
        ((_x distance _center) <= _radius)
        && { !((_x getVariable ["PHEN_ADP_cat", 0]) in _ignored) }
        && {(_x getVariable ["PHEN_ADP_lockedUntil", 0]) <= _now}
        && { (!([_turret, _x] call PHEN_ADP_fnc_tooLow)) }
        && {
            _launchPos = (_x getVariable ["PHEN_ADP_launchPos", []]);
            ((_launchPos isEqualTo []) || { (((getPosASL _x) vectorDistance _launchPos) > PHEN_ADP_LAUNCH_SAFE_DIST) })
        }
        && {
            PHEN_ADP_friendlyFire
            || {
                private _threatSide = _x getVariable ["PHEN_ADP_side", sideUnknown];
                _threatSide isEqualTo sideUnknown
                || {[_threatSide, _turretSide] call BIS_fnc_sideIsEnemy}
            }
        }
    }
};

//target picker; returns objnull when not
PHEN_ADP_fnc_pickForTurret = {
    params [["_turret", objNull, [objNull]], ["_range", 0, [0]]];

    private _mode = _turret getVariable ["PHEN_ADP_mode", 0];
    if (_mode isEqualTo 0) exitWith {objNull};
    if !(someAmmo _turret) exitWith {objNull};

    private _crewed = PHEN_ADP_pauseWhenCrewed && {((crew _turret) findIf {isPlayer _x}) isNotEqualTo -1};
    if (_crewed) exitWith {objNull};

    private _now = CBA_missionTime;

    private _candidates = ([_turret, _turret, _range] call PHEN_ADP_fnc_threatsNear);
    if (_candidates isEqualTo []) exitWith {objNull};

    _real = (_candidates select { ((_x getVariable ["PHEN_ADP_cat", 0]) isNotEqualTo PHEN_ADP_CAT_CINEMATIC) });
    if (_real isNotEqualTo []) then { _candidates = _real }; //cinematic targets last!

    private _target = [_candidates, _turret, _mode] call PHEN_ADP_fnc_pickTarget;
    if (isNull _target) exitWith {objNull};

    //quick lock, the engagement loop keeps tracking it as long as the turret holds it
    _target setVariable ["PHEN_ADP_lockedUntil", _now + 5];
    _target
};

//tracker loop, one wae that queues its own next tick
PHEN_ADP_fnc_trackerTick = {
    params [["_run", 0, [0]]];
    if (!PHEN_ADP_trackerActive || {_run isNotEqualTo PHEN_ADP_trackerRun}) exitWith {};

    //next delay calc before any exit statement; bc always needs to updated properly
    _load = ((count PHEN_ADP_threats) * (count PHEN_ADP_batteries));
    _delay = linearConversion [0, PHEN_ADP_TRACKER_LOAD_FULL, _load, PHEN_ADP_TRACKER_DELAY_MIN, PHEN_ADP_TRACKER_DELAY_MAX, true];
    [PHEN_ADP_fnc_trackerTick, [_run], _delay] call CBA_fnc_waitAndExecute; //call itself again on a dynamic delay

    PHEN_ADP_threats = PHEN_ADP_threats select {
        !isNull _x
        && {alive _x}
        && {
            private _cat = _x getVariable ["PHEN_ADP_cat", PHEN_ADP_CAT_MISSILE];
            //case for landed drones; basically just waiting bit
            if (_cat isEqualTo PHEN_ADP_CAT_DRONE) then {
                private _airborne = !(isTouchingGround _x) && {((getPosATL _x) select 2) > 20};
                _airborne || {CBA_missionTime < (_x getVariable ["PHEN_ADP_droneWait", 0])}
            } else {
                if (_cat isEqualTo PHEN_ADP_CAT_CINEMATIC) then { (((getPos _x) select 2) > PHEN_ADP_cinematicMinHeight) } else { true }
            }
        }
    }; //no exitWithhere, #select returns the exitWith value instead of array

    PHEN_ADP_batteries = PHEN_ADP_batteries select {!isNull _x && {alive _x}};

    if (PHEN_ADP_threats isEqualTo [] || {PHEN_ADP_batteries isEqualTo []}) exitWith {
        call PHEN_ADP_fnc_stopTracker;
    };

    private _now = CBA_missionTime;

    {
        private _turret = _x;
        //zeus placed = local to zeus client fix
        if !(local _turret) then {
            _commander = (effectiveCommander _turret);
            _playerUsed = (((crew _turret) findIf { ((isPlayer _x) || { (!isNull (_x getVariable ["bis_fnc_moduleRemoteControl_owner", objNull])) }) }) isNotEqualTo -1);
            _uavUsed = (((UAVControl _turret) select 1) isNotEqualTo "");
            if ((!_playerUsed) && { (!_uavUsed) } && { (!isNull _commander) } && { (_now > (_turret getVariable ["PHEN_ADP_claimAt", 0])) }) then {
                _turret setVariable ["PHEN_ADP_claimAt", _now + 5];
                _turret setVariable ["acex_headless_blacklist", true, true];
                (group _commander) setGroupOwner 2;
            };
            continue
        };

        private _configSetup = _turret getVariable ["PHEN_ADP_configSetup", createHashMap];
        private _range = (_configSetup getOrDefault ["range", 0]) * PHEN_ADP_rangeMultiplier;
        private _isMissile = (_configSetup getOrDefault ["mode", "gun"]) isEqualTo "missile";

        //has to go ABOVE the busy check, a turret mid engagement is busy
        if (_turret getVariable ["PHEN_ADP_engaging", false]) then {
            private _engaged = _turret getVariable ["PHEN_ADP_engageTarget", objNull];
            private _lost = isNull _engaged
                || {!alive _engaged}
                || {(PHEN_ADP_threats find _engaged) isEqualTo -1}
                || {(_engaged distance _turret) > _range}
                || { ([_turret, _engaged] call PHEN_ADP_fnc_tooLow) }
                || { (_now > (_turret getVariable ["PHEN_ADP_engageUntil", 1e10])) };

            if (!_lost) then {
                //ensure two turrets dont waste on a single target
                _engaged setVariable ["PHEN_ADP_lockedUntil", _now + 5];

                private _proxy = _turret getVariable ["PHEN_ADP_proxy", objNull];
                _offset = (_turret getVariable ["PHEN_ADP_proxyOffset", [0, 5, 0]]);
                _leash = ((vectorMagnitude _offset) + 50);
                _leftBehind = ((!isNull _proxy) && { (((attachedTo _proxy) isNotEqualTo _engaged) || { ((_proxy distance _engaged) > _leash) }) });
                if (_leftBehind) then {
                    detach _proxy;
                    _proxy attachTo [_engaged, _offset];
                };

                if (_now > (_turret getVariable ["PHEN_ADP_orderAt", 0])) then {
                    _turret setVariable ["PHEN_ADP_orderAt", _now + 1];
                    _jitter = ((!_isMissile) && { ((_engaged getVariable ["PHEN_ADP_cat", 0]) isEqualTo PHEN_ADP_CAT_CINEMATIC) } && { ((random 1) < PHEN_ADP_CINEMATIC_JITTER_CHANCE) });
                    if (_jitter) then {
                        _offset = (call PHEN_ADP_fnc_cinematicOffset);
                        _proxy attachTo [_engaged, _offset];
                        _turret setVariable ["PHEN_ADP_proxyOffset", _offset];
                    };
                    [_turret, _proxy] call PHEN_ADP_fnc_shareProxy;
                    if (!_isMissile) then {[_turret, _proxy] call PHEN_ADP_fnc_setTargetbehaviour};
                };
            } else {
                //target swap; no cleanup or anything yet just a new target
                [_turret, false] call PHEN_ADP_fnc_endEngage;

                private _next = [_turret, _range] call PHEN_ADP_fnc_pickForTurret;
                if (isNull _next) then {
                    [_turret, _turret getVariable ["PHEN_ADP_proxy", objNull]] call PHEN_ADP_fnc_pauseProxy;
                } else {
                    [_turret, _next, _configSetup] call PHEN_ADP_fnc_engage;
                };
            };
      }; //runs until the shell is dead, off the list or out of reach

        //`endEngage` clears the flag, and a target swap sets it straight back
        if (_turret getVariable ["PHEN_ADP_engaging", false]) then { continue };

        private _busyUntil = _turret getVariable ["PHEN_ADP_busyUntil", 0];
        if (_now < _busyUntil) then { continue };

        private _target = [_turret, _range] call PHEN_ADP_fnc_pickForTurret;
        if (isNull _target) then { continue };

        _turret setVariable ["PHEN_ADP_busyUntil", _now + (_configSetup getOrDefault ["shotDelay", 2])];
        [_turret, _target, _configSetup] call PHEN_ADP_fnc_engage;
    } forEach PHEN_ADP_batteries;
};

//filter candidates, mode 1 random, 2 closest, 3 earliest ANd nearest
PHEN_ADP_fnc_pickTarget = {
    params [["_candidates", [], [[]]], ["_turret", objNull, [objNull]], ["_mode", 3, [0]]];

    if (_candidates isEqualTo []) exitWith { objNull };
    if (_mode isEqualTo 1) exitWith { selectRandom _candidates };

    if (_mode isEqualTo 2) exitWith {
        private _best = objNull;
        private _bestDistance = 1e10;
        {
            private _distance = _x distance _turret;
            if (_distance < _bestDistance) then {
                _best = _x;
                _bestDistance = _distance;
            };
        } forEach _candidates;
        _best
    };

    private _best = objNull;
    private _bestScore = 1e10;
    private _turretPos = getPosASL _turret;

    {
        private _pos = getPosASL _x;
        private _velocity = velocity _x;
        private _climb = -(_velocity select 2);
        private _altitude = (_pos select 2) - (_turretPos select 2);
        private _root = (_climb ^ 2) + (2 * 9.81 * _altitude);

        if (_root >= 0) then {
            private _impactTime = (_climb + sqrt _root) / 9.81;
            private _impactPos = [
                (_pos select 0) + ((_velocity select 0) * _impactTime),
                (_pos select 1) + ((_velocity select 1) * _impactTime)
            ];
            //eight meters miss distance is ~about a second of warning
            private _score = (_turretPos distance2D _impactPos) + (_impactTime * 8);

            private _cat = _x getVariable ["PHEN_ADP_cat", PHEN_ADP_CAT_BALLISTIC];
            if (_cat isEqualTo PHEN_ADP_CAT_MISSILE) then {_score = _score * 0.5};
            if (_cat isEqualTo PHEN_ADP_CAT_DRONE) then {_score = _score * 1.5};

            if (_score < _bestScore) then {
                _best = _x;
                _bestScore = _score;
            };
        };
    } forEach _candidates;

    if (isNull _best) then {_best = selectRandom _candidates};
    _best
};

PHEN_ADP_fnc_cinematicOffset = {
    _direction = (vectorNormalized [((random 2) - 1), ((random 2) - 1), ((random 1.4) - 0.7)]);
    (_direction vectorMultiply (random PHEN_ADP_CINEMATIC_OFFSET))
};

PHEN_ADP_fnc_engage = {
    params [["_turret", objNull, [objNull]], ["_target", objNull, [objNull]], ["_configSetup", createHashMap, [createHashMap]]];

    if (isNull _turret || {isNull _target}) exitWith {};

    _turret setVehicleRadar 1; //resets in pauseproxy

    [_turret] call PHEN_ADP_fnc_alarm;

    _turret setVariable ["PHEN_ADP_engaging", true];
    _turret setVariable ["PHEN_ADP_engageTarget", _target];

    _turret setVariable ["PHEN_ADP_engageId", (_turret getVariable ["PHEN_ADP_engageId", 0]) + 1];

    if ((_configSetup getOrDefault ["mode", "gun"]) isEqualTo "missile") exitWith {
        [_turret, _target, _configSetup] call PHEN_ADP_fnc_engageMissile;
    };

    [_turret, _target, _configSetup] call PHEN_ADP_fnc_engageGun;
};

// attach the proxy to the shell, set behaviour
//no scripted aiming, and no forced firing; basegame does all the rest
PHEN_ADP_fnc_engageGun = {
    params [["_turret", objNull, [objNull]], ["_target", objNull, [objNull]], ["_configSetup", createHashMap, [createHashMap]]];

    private _proxy = _turret call PHEN_ADP_fnc_getProxy;
    if (isNull _proxy) exitWith {[_turret] call PHEN_ADP_fnc_endEngage};

    [_proxy, _turret] call PHEN_ADP_fnc_crewProxy;

    _turret setVariable ["PHEN_ADP_engageSpeed", _configSetup getOrDefault ["muzzleSpeed", 900]];
    _turret setVariable ["PHEN_ADP_engageShotAt", 0];
    _turret setVariable ["PHEN_ADP_orderAt", CBA_missionTime + 1];

    _offset = [0, 5, 0];
    _engageUntil = 1e10;

    if ((_target getVariable ["PHEN_ADP_cat", 0]) isEqualTo PHEN_ADP_CAT_CINEMATIC) then {
        _offset = (call PHEN_ADP_fnc_cinematicOffset);
        _engageUntil = (CBA_missionTime + (random PHEN_ADP_CINEMATIC_BURST));
    };
    _turret setVariable ["PHEN_ADP_engageUntil", _engageUntil];

    detach _proxy;
    _proxy attachTo [_target, _offset];
    _turret setVariable ["PHEN_ADP_proxyOffset", _offset];
    [_turret, _proxy] call PHEN_ADP_fnc_shareProxy;

    //a gunner in a safe or yellow group will not shoot at anything, so we fix that
    private _gunner = gunner _turret;
    if (!isNull _gunner) then {
        _gunner enableAI "TARGET";
        _gunner enableAI "AUTOTARGET";
        (group _gunner) setCombatMode "RED";
    };

    [_turret, _proxy] call PHEN_ADP_fnc_setTargetbehaviour;
};

PHEN_ADP_fnc_setTargetbehaviour = {
    params [["_turret", objNull, [objNull]], ["_proxy", objNull, [objNull]]];

    if (isNull _turret || {isNull _proxy}) exitWith {};

    _turret reveal [_proxy, 4];
    _turret doWatch _proxy;
    _turret doTarget _proxy;
    _turret doFire _proxy;
};

PHEN_ADP_fnc_engageMissile = {
    params [["_turret", objNull, [objNull]], ["_target", objNull, [objNull]], ["_configSetup", createHashMap, [createHashMap]]];

    private _proxy = _turret call PHEN_ADP_fnc_getProxy;
    if (!isNull _proxy) then {
        [_proxy, _turret] call PHEN_ADP_fnc_crewProxy;
        _offset = [0, 5, 0];
        if ((_target getVariable ["PHEN_ADP_cat", 0]) isEqualTo PHEN_ADP_CAT_CINEMATIC) then { _offset = (call PHEN_ADP_fnc_cinematicOffset) };
        detach _proxy;
        _proxy attachTo [_target, _offset];
        _turret setVariable ["PHEN_ADP_proxyOffset", _offset];
        [_turret, _proxy] call PHEN_ADP_fnc_shareProxy;
    };

    private _aimPos = getPosASL _target;
    _aimPos set [2, (_aimPos select 2) + (((_turret distance2D _target) * tan 22) max 400)];
    _turret doTarget objNull;
    _turret doWatch (ASLToAGL _aimPos);

    if !(_configSetup getOrDefault ["needsAiming", true]) exitWith {
        [_turret, _target] call PHEN_ADP_fnc_fireInterceptor;
    };

    [{
        params ["_turret", "_target", "_aimPos", "_deadline"];
        if (CBA_missionTime > _deadline) exitWith {true};
        if (isNull _turret || {isNull _target} || {!alive _target}) exitWith {true};

        //wait for turret gun allignment
        private _direction = _turret weaponDirection (currentWeapon _turret);
        private _wanted = (getPosASL _turret) vectorFromTo _aimPos;
        (_direction vectorCos _wanted) > 0.95
    }, {
        params ["_turret", "_target", "_aimPos"];
        if (isNull _turret) exitWith {};

        //tick may/can have handed this launcher a different shell while it was still turning
        if (_target isNotEqualTo (_turret getVariable ["PHEN_ADP_engageTarget", objNull])) exitWith {};

        //gotta check it again here
        private _direction = _turret weaponDirection (currentWeapon _turret);
        private _wanted = (getPosASL _turret) vectorFromTo _aimPos;
        private _aligned = (_direction vectorCos _wanted) > 0.95;
        private _elevation = _direction select 2;

        _turret doWatch objNull;
        if (!_aligned) exitWith {[_turret] call PHEN_ADP_fnc_endEngage};
        if (_elevation < 0.1) exitWith {[_turret] call PHEN_ADP_fnc_endEngage};

        [_turret, _target] call PHEN_ADP_fnc_fireInterceptor;
    }, [_turret, _target, _aimPos, CBA_missionTime + 5]] call CBA_fnc_waitUntilAndExecute;
};

// save target on turret and fire (doWatch STAYS ON, and gets reset after)
PHEN_ADP_fnc_fireInterceptor = {
    params [["_turret", objNull, [objNull]], ["_target", objNull, [objNull]]];

    if (isNull _turret) exitWith {};

    private _canFire = !isNull _target && {alive _target} && {local _turret} && {someAmmo _turret};
    if (!_canFire) exitWith {[_turret] call PHEN_ADP_fnc_endEngage};

    _turret setVariable ["PHEN_ADP_currentTarget", _target];

    private _proxy = _turret getVariable ["PHEN_ADP_proxy", objNull];
    if (!isNull _proxy) then {
        _turret reveal [_proxy, 4];
        _turret doTarget _proxy;
    };

    //ACE puts its IR seeker on any AI fired round and that cannot see an invisible proxy, so off for the shot
    private _aceWas = missionNamespace getVariable ["ace_missileguidance_enabled", -1];
    if (_aceWas > 1) then {
        ace_missileguidance_enabled = 1;
        [{ace_missileguidance_enabled = _this}, _aceWas, 0.5] call CBA_fnc_waitAndExecute;
    };

    //the AI will not fire this itself so force it
    //[0] is the main turret like 99% of the time so this is fineeeee
    [_turret, currentWeapon _turret, [0]] call BIS_fnc_fire;

    private _engageId = _turret getVariable ["PHEN_ADP_engageId", 0];
    [{
        params ["_turret", "_engageId"];
        if (isNull _turret) exitWith {};
        if (_engageId isNotEqualTo (_turret getVariable ["PHEN_ADP_engageId", 0])) exitWith {};
        _turret doWatch objNull;
    }, [_turret, _engageId], 4] call CBA_fnc_waitAndExecute;
};

// _object: object to add/remove
// _action: 0 = remove, 1 = add
// _persistent: true = keep synced until object is destroyed, false = run once
PHEN_ADP_ZeusEditableObject = {
    params [
        ["_object", objNull, [objNull]],
        ["_action", 1, [0]],
        ["_persistent", false, [false]]
    ];

    if (isNull _object) exitWith {
        diag_log "[PHEN_ADP_ZeusEditableObject] ERROR: Null object passed.";
    };

    if !(_action in [0,1]) exitWith {
        diag_log format ["[PHEN_ADP_ZeusEditableObject] ERROR: Invalid action %1", _action];
    };

    private _apply = {
        params ["_object","_action"];
        _fnc = (["removeCuratorEditableObjects", "addCuratorEditableObjects"] select _action);
        {
            [_x, [[_object], true]] remoteExecCall [_fnc, 0, _object];
        } forEach allCurators;
    };

    [_object, _action] call _apply;

    if (_persistent) then {
        [PHEN_ADP_fnc_zeusEditableLoop, [_object, _action, _apply], 10] call CBA_fnc_waitAndExecute;
    };
};

//re-applies until the object is dead
PHEN_ADP_fnc_zeusEditableLoop = {
    params [["_object", objNull, [objNull]], ["_action", 1, [0]], ["_apply", {}, [{}]]];
    if (isNull _object || {!alive _object}) exitWith {};

    [_object, _action] call _apply;
    [PHEN_ADP_fnc_zeusEditableLoop, _this, 10] call CBA_fnc_waitAndExecute;
};


// every proxy crew on a side shares ONE group
PHEN_ADP_fnc_getProxyGroup = {
    params [["_side", east, [east]]];

    private _key = str _side;
    private _group = PHEN_ADP_proxyGroups getOrDefault [_key, grpNull];
    if (!isNull _group) exitWith {_group};

    _group = createGroup [_side, true];
    PHEN_ADP_proxyGroups set [_key, _group];
    _group
};

// crew the proxy and put its crew in the shared group
PHEN_ADP_fnc_crewProxy = {
    params [["_proxy", objNull, [objNull]], ["_turret", objNull, [objNull]]];

    if (isNull _proxy) exitWith {};
    if ((crew _proxy) isNotEqualTo []) exitWith {};

    createVehicleCrew _proxy;

    private _units = crew _proxy;
    if (_units isEqualTo []) exitWith {};
    {
        _x setVariable ["zen_common_autoAddObject", false];
        _x setVariable ["ace_zeus_addObject", false];
    } forEach _units;

    private _spawnedIn = group (_units select 0);
    private _crewSide = (side (_units select 0));
    private _shared = [_crewSide] call PHEN_ADP_fnc_getProxyGroup;
    if !([_crewSide, (side _turret)] call BIS_fnc_sideIsEnemy) then { { _x addRating -10000 } forEach _units };

    if (isNull _shared || {_spawnedIn isEqualTo _shared}) exitWith {};

    _units joinSilent _shared;
    if ((units _spawnedIn) isEqualTo []) then {deleteGroup _spawnedIn};
};

PHEN_ADP_fnc_shareProxy = {
    params [["_turret", objNull, [objNull]], ["_proxy", objNull, [objNull]]];

    if (isNull _turret || {isNull _proxy}) exitWith {};

    private _side = side _turret;
    _proxy confirmSensorTarget [_side, true];
    _side reportRemoteTarget [_proxy, 3];
};

// hidden target proxy creation part
//ai be aimting at this and not the projectile
PHEN_ADP_fnc_getProxy = {
    params [["_turret", objNull, [objNull]]];

    private _turretSide = side _turret;
    private _pick = PHEN_ADP_PROXY_BY_SIDE findIf {[_x select 0, _turretSide] call BIS_fnc_sideIsEnemy};
    private _class = PHEN_ADP_PROXY_FALLBACK;
    if (_pick isNotEqualTo -1) then {_class = (PHEN_ADP_PROXY_BY_SIDE select _pick) select 1};

    private _proxy = _turret getVariable ["PHEN_ADP_proxy", objNull];
    if ((typeOf _proxy) isEqualTo _class) exitWith {_proxy}; //ONLY one!
    if (!isNull _proxy) then {
        deleteVehicleCrew _proxy;
        deleteVehicle _proxy;
    };

    _proxy = createVehicle [_class, [0, 0, 500], [], 0, "CAN_COLLIDE"];
    _proxy setVariable ["zen_common_autoAddObject", false]; // ZEN autoadd compat
    _proxy setVariable ["ace_zeus_addObject", false];
    [_proxy, 2] remoteExec ["setFeatureType", 0];
    [_proxy, 2] remoteExec ["setFeatureType", 0];
    [{ params ["_proxy"];[_proxy, 0] remoteExecCall ["PHEN_ADP_ZeusEditableObject", 2]; }, [_proxy], 1] call CBA_fnc_waitAndExecute;

    _proxy allowDamage false;
    _proxy attachTo [_turret, [0, 0, -12001]];
    _proxy setVariable ["PHEN_ADP_isProxy", true, true];
    _turret setVariable ["PHEN_ADP_proxy", _proxy];

    _proxy
};

// engagement done; give the gun back, save the proxy under the turret
PHEN_ADP_fnc_pauseProxy = {
    params [["_turret", objNull, [objNull]], ["_proxy", objNull, [objNull]]];

    if (!isNull _proxy) then {
        detach _proxy;
        deleteVehicleCrew _proxy;
        if (!isNull _turret) then {_proxy confirmSensorTarget [side _turret, false]};
    };

    private _keep = !isNull _turret && {alive _turret};
    if (_keep) then {
        _turret setVehicleRadar 0;

        private _configSetup = _turret getVariable ["PHEN_ADP_configSetup", createHashMap];
        _turret setVariable ["PHEN_ADP_busyUntil", CBA_missionTime + (_configSetup getOrDefault ["shotDelay", 2])];
        // {_x enableAI "AUTOTARGET"} forEach (crew _turret);

        if (!isNull _proxy) then {
            _turret doTarget objNull;
            _turret doWatch objNull;
            _proxy attachTo [_turret, [0, 0, -12001]];
        };
    } else {
        if (!isNull _proxy) then {deleteVehicle _proxy};
        if (!isNull _turret) then {_turret setVariable ["PHEN_ADP_proxy", objNull]};
    };
};

// setMissileTarget is the main way, unguided/ACE missileguide overwrite wont work with base-game so scripted fallback
PHEN_ADP_fnc_guideMissile = {
    params [["_missile", objNull, [objNull]], ["_target", objNull, [objNull]], ["_configSetup", createHashMap, [createHashMap]], ["_turret", objNull, [objNull]], ["_isPart", false, [false]]];

    private _engageId = _turret getVariable ["PHEN_ADP_engageId", 0];
    if (isNull _missile || {isNull _target}) exitWith {[_turret, true, _engageId] call PHEN_ADP_fnc_endEngage};

    private _ammoCfg = configFile >> "CfgAmmo" >> (typeOf _missile);

    //a round with no maneuvrability cannot fly/steer etc
    private _canTurn = (getNumber (_ammoCfg >> "maneuvrability")) > 0;

    //the proxy is attached to the artyshell
    private _proxy = if (_isPart) then { objNull } else { (_turret getVariable ["PHEN_ADP_proxy", objNull]) };
    private _engine = _canTurn && {!isNull _proxy};
    if (_engine) then {_missile setMissileTarget [_proxy, true]};

    //cinematic
    _aimAt = _target;
    if ((_target getVariable ["PHEN_ADP_cat", 0]) isEqualTo PHEN_ADP_CAT_CINEMATIC) then { _aimAt = _proxy };

    _splits = ((!_isPart) && { ((_configSetup getOrDefault ["clusterAmmo", ""]) isNotEqualTo "") } && { ((_target getVariable ["PHEN_ADP_cat", 0]) isNotEqualTo PHEN_ADP_CAT_CINEMATIC) });

    private _top = getNumber (_ammoCfg >> "maxSpeed");
    if (_top <= 0) then {_top = 250};

    private _state = createHashMapFromArray [
        ["proxy", _proxy],
        ["engine", _engine],
        ["held", false],
        ["fails", 0],
        ["top", _top],
        ["closest", (_missile distance _aimAt)],
        ["deadline", CBA_missionTime + 45],   //self destructs max time cap
        ["armed", CBA_missionTime + 3],
        ["fuze", _configSetup getOrDefault ["fuzeRadius", 12]],
        ["lastTick", CBA_missionTime],
        ["commanded", vectorMagnitude (velocity _missile)],
        ["split", _splits],
        ["setup", _configSetup]
    ];

    [{
        params ["_args", "_handle"];
        _args params ["_missile", "_target", "_state", "_turret", "_engageId", "_aimAt"];

        private _dead = isNull _missile
            || {!alive _missile}
            || {isNull _target}
            || {!alive _target}
            || { (isNull _aimAt) }
            || { ((PHEN_ADP_threats find _target) isEqualTo -1) }
            || {CBA_missionTime > (_state get "deadline")};

        if (_dead) exitWith {
            _handle call CBA_fnc_removePerFrameHandler;
            [_turret, true, _engageId] call PHEN_ADP_fnc_endEngage;
            if (!isNull _missile && {alive _missile}) then {triggerAmmo _missile};
        };

        private _missilePos = getPosASL _missile;
        private _targetPos = (getPosASL _aimAt);
        private _lineOfSight = _targetPos vectorDiff _missilePos;
        private _distance = vectorMagnitude _lineOfSight;

        if ((_state get "split") && { (_distance <= 300) }) exitWith {
            _handle call CBA_fnc_removePerFrameHandler;
            [_missile, _target, (_state get "setup"), _turret, _engageId] call PHEN_ADP_fnc_splitInterceptor;
        };

        if (_distance <= (_state get "fuze")) exitWith {
            _handle call CBA_fnc_removePerFrameHandler;
            [_turret, true, _engageId] call PHEN_ADP_fnc_endEngage;
            [_target, _missile] call PHEN_ADP_fnc_intercept;
        };

        private _closest = _state get "closest";
        if (_distance < _closest) then {
            _state set ["closest", _distance];
            _closest = _distance;
        };

        private _missed = _distance > (_closest + 120) && {CBA_missionTime > (_state get "armed")};
        if (_missed) exitWith {
            _handle call CBA_fnc_removePerFrameHandler;
            [_turret, true, _engageId] call PHEN_ADP_fnc_endEngage;
            _target setVariable ["PHEN_ADP_lockedUntil", 0];
            triggerAmmo _missile;
        }; //120m away from closest point is a miss mostly

        if (_state get "engine") exitWith {
            private _proxy = _state get "proxy";

            if ((vehicle (missileTarget _missile)) isEqualTo _proxy) then {
                _state set ["held", true];
                _state set ["fails", 0];
            } else {
                _missile setMissileTarget [_proxy, true];

                if !(_state get "held") then {
                    private _fails = (_state get "fails") + 1;
                    _state set ["fails", _fails];
                    if (_fails > 3) then {_state set ["engine", false]};
                };
            };
        };

        private _now = CBA_missionTime;
        private _frameTime = ((_now - (_state get "lastTick")) max 0.001) min 0.1;
        _state set ["lastTick", _now];

        private _top = _state get "top";
        private _speed = ((_state get "commanded") + ((_top / 2) * _frameTime)) min _top;
        _state set ["commanded", _speed];

        private _missileVelocity = velocity _missile;
        private _targetVelocity = velocity _target;
        private _closingSpeed = (vectorMagnitude (_targetVelocity vectorDiff _missileVelocity)) max 1;
        private _timeToGo = (_distance / _closingSpeed) min 7;
        private _wanted = vectorNormalized (_lineOfSight vectorAdd (_targetVelocity vectorMultiply _timeToGo));

        private _current = vectorNormalized _missileVelocity;
        private _angle = acos (((_current vectorCos _wanted) min 1) max -1);
        private _maxTurn = 120 * _frameTime;   //120 deg/s
        private _steer = _wanted;
        if (_angle > _maxTurn) then {
            _steer = vectorNormalized (_current vectorAdd ((_wanted vectorDiff _current) vectorMultiply (_maxTurn / _angle)));
        };

        private _up = [0, 0, 1] vectorDiff (_steer vectorMultiply (_steer select 2));
        if ((vectorMagnitude _up) < 0.01) then {_up = [0, 1, 0]};

        _missile setVectorDirAndUp [_steer, vectorNormalized _up];
        _missile setVelocity (_steer vectorMultiply _speed);
    }, 0.01, [_missile, _target, _state, _turret, _engageId, _aimAt]] call CBA_fnc_addPerFrameHandler;
};

PHEN_ADP_fnc_spawnInterceptor = {
    params [["_ammo", "", [""]], ["_posASL", [0, 0, 0], [[]]], ["_dir", [0, 1, 0], [[]]], ["_up", [0, 0, 1], [[]]], ["_velocity", [0, 0, 0], [[]]], ["_turret", objNull, [objNull]]];

    _interceptor = (createVehicle [_ammo, (ASLToAGL _posASL), [], 0, "CAN_COLLIDE"]);
    _interceptor setPosASL _posASL;
    _interceptor setVectorDirAndUp [_dir, _up];
    _interceptor setVelocity _velocity;
    _interceptor setShotParents [_turret, (gunner _turret)];

    //ProjectileCreated can run before setShotParents and list our own round as a threat
    _index = (PHEN_ADP_threats find _interceptor);
    if (_index isNotEqualTo -1) then { PHEN_ADP_threats deleteAt _index };

    _interceptor
};

PHEN_ADP_fnc_splitInterceptor = {
    params [["_missile", objNull, [objNull]], ["_target", objNull, [objNull]], ["_configSetup", createHashMap, [createHashMap]], ["_turret", objNull, [objNull]], ["_engageId", -1, [0]]];

    [_turret, true, _engageId] call PHEN_ADP_fnc_endEngage;
    if (isNull _missile) exitWith {};
    if (!alive _turret) exitWith { triggerAmmo _missile };

    _splitPos = (getPosASL _missile);
    _carrierVelocity = (velocity _missile);
    _carrierUp = (vectorUp _missile);
    _splitSpeed = (vectorMagnitude _carrierVelocity);
    deleteVehicle _missile;

    _ClusterBoom = (_configSetup getOrDefault ["clusterAmmo", ""]);
    _splitCount = (_configSetup getOrDefault ["clusterCount", 4]);

    _nearby = (([_turret, _target, 600] call PHEN_ADP_fnc_threatsNear) select {
        ((_x isNotEqualTo _target)
        && { ((_x getVariable ["PHEN_ADP_cat", 0]) isNotEqualTo PHEN_ADP_CAT_CINEMATIC) }
        && { ((_carrierVelocity vectorCos (_splitPos vectorFromTo (getPosASL _x))) > 0) })
    });
    _nearby = ([_nearby, [_target], { (_input0 distance _x) }, "ASCEND"] call BIS_fnc_sortBy);
    _splitTargets = ([_target] + (_nearby select [0, (_splitCount - 1)]));

    for "_splitIndex" from 0 to (_splitCount - 1) do {
        _splitTarget = (_splitTargets param [_splitIndex, _target]);
        _splitTarget setVariable ["PHEN_ADP_lockedUntil", (CBA_missionTime + 5)];

        _direction = (_splitPos vectorFromTo (getPosASL _splitTarget));
        _split = ([_ClusterBoom, _splitPos, _direction, _carrierUp, (_direction vectorMultiply _splitSpeed), _turret] call PHEN_ADP_fnc_spawnInterceptor);
        [_split, _splitTarget, _configSetup, _turret, true] call PHEN_ADP_fnc_guideMissile;
    };
};

// resolve one intercept; if failed accuracy rollchance EXITwith
PHEN_ADP_fnc_intercept = {
    params [["_threat", objNull, [objNull]], ["_interceptor", objNull, [objNull]]];

    if (!isServer) exitWith {};
    if (isNull _threat || {!alive _threat}) exitWith {};

    //rolled a miss? == round is free to blow up in le sky
    if (random 1 > PHEN_ADP_accuracy) exitWith {
        _threat setVariable ["PHEN_ADP_lockedUntil", 0];

        private _flyOn = !isNull _interceptor && {alive _interceptor};
        if (_flyOn) then {_interceptor setMissileTarget [objNull, true]};
    };

    //cinematic, no kill; looks like flak
    if ((_threat getVariable ["PHEN_ADP_cat", 0]) isEqualTo PHEN_ADP_CAT_CINEMATIC) exitWith {
        if ((!isNull _interceptor) && { (alive _interceptor) }) exitWith { triggerAmmo _interceptor };
        _burstPos = ((getPosASL _threat) vectorAdd (call PHEN_ADP_fnc_cinematicOffset));
        _burst = (createVehicle [(selectRandom PHEN_ADP_BURST_CLASSES), (ASLToAGL _burstPos), [], 0, "CAN_COLLIDE"]);
        triggerAmmo _burst;
    };

    private _position = getPosASL _threat;
    if (!isNull _interceptor && {alive _interceptor}) then {triggerAmmo _interceptor};

    private _index = PHEN_ADP_threats find _threat;
    if (_index isNotEqualTo -1) then {PHEN_ADP_threats deleteAt _index};

    private _isDrone = (_threat getVariable ["PHEN_ADP_cat", 0]) isEqualTo PHEN_ADP_CAT_DRONE;
    _type = (typeOf _threat);
    _isCarrier = ((getText (configFile >> "CfgAmmo" >> _type >> "simulation")) isEqualTo "shotSubmunitions");
    _shooter = ((getShotParents _threat) param [0, objNull]);
    switch (true) do {
        case (_isDrone): { _threat setDamage 0.99 };
        //deleted so the carrier never spills bomblets
        case (_isCarrier): {
            deleteVehicle _threat;
            ["PHEN_ADP_killRound", [_type, _shooter, _position, true]] call CBA_fnc_remoteEvent;
        };
        default {
            triggerAmmo _threat;
            ["PHEN_ADP_killRound", [_type, _shooter, _position, false]] call CBA_fnc_remoteEvent;
        };
    };

    private _burst = createVehicle [selectRandom PHEN_ADP_BURST_CLASSES, ASLToAGL _position, [], 0, "CAN_COLLIDE"];
    triggerAmmo _burst;
};

PHEN_ADP_fnc_killRound = {
    params [["_type", "", [""]], ["_shooter", objNull, [objNull]], ["_posASL", [0, 0, 0], [[]]], ["_isCarrier", false, [false]]];

    _rounds = ((nearestObjects [(ASLToAGL _posASL), [_type], 300]) select { (local _x) });
    _sameShooter = (_rounds select { (((getShotParents _x) param [0, objNull]) isEqualTo _shooter) });
    if (_sameShooter isNotEqualTo []) then { _rounds = _sameShooter };
    if (_rounds isEqualTo []) exitWith {};

    _round = (_rounds select 0);
    if (_isCarrier) exitWith { deleteVehicle _round };
    triggerAmmo _round;
};

// sound incoming siren
PHEN_ADP_fnc_alarm = {
    params [["_turret", objNull, [objNull]]];

    if (!PHEN_ADP_alarmEnabled) exitWith {};
    if (isNull _turret) exitWith {};
    if !(_turret getVariable ["PHEN_ADP_alarm", true]) exitWith {};

    _soundClass = switch (side _turret) do {
        case west:       { PHEN_ADP_alarmSound_BLUFOR };
        case east:       { PHEN_ADP_alarmSound_OPFOR };
        case resistance: { PHEN_ADP_alarmSound_INDFOR };
        default          { PHEN_ADP_alarmSound_CIV };
    };
    if (_soundClass isEqualTo "") exitWith {};

    private _now = CBA_missionTime;
    PHEN_ADP_alarmsSounding = PHEN_ADP_alarmsSounding select {(_x select 1) > _now};
    private _pos = getPosASL _turret;
    private _heard = PHEN_ADP_alarmsSounding findIf {(_x select 0) distance _pos < 600};
    if (_heard isNotEqualTo -1) exitWith {};

    _duration = (getNumber (configFile >> "CfgSounds" >> _soundClass >> "duration"));
    PHEN_ADP_alarmsSounding pushBack [_pos, _now + _duration + PHEN_ADP_alarmCooldown];

    private _speakers = [];
    {
        private _found = _turret nearObjects [_x, 300];
        _speakers append (_found select {alive _x});
    } forEach PHEN_ADP_SPEAKER_CLASSES;

    ["PHEN_ADP_alarm", [_turret, _speakers, _soundClass]] call CBA_fnc_globalEvent;
};

PHEN_ADP_fnc_playAlarm = {
    params [["_turret", objNull, [objNull]], ["_speakers", [], [[]]], ["_soundClass", "", [""]]];

    if (!hasInterface) exitWith {};
    if (isNull _turret) exitWith {};
    if (PHEN_ADP_alarmVolume <= 0) exitWith {};

    _sound = (getArray (configFile >> "CfgSounds" >> _soundClass >> "sound"));
    if (_sound isEqualTo []) exitWith {};
    _sound params [["_file", "", [""]], ["_volume", 1, [0]], ["_pitch", 1, [0]], ["_range", 1200, [0]]];
    _range = _range * PHEN_ADP_alarmVolume;

    private _live = _speakers select {!isNull _x && {alive _x}};

    if (_live isEqualTo []) exitWith {
        playSound3D [_file, _turret, false, (getPosASL _turret), _volume, _pitch, _range, 0, true];
    };

    {
        playSound3D [_file, _x, false, (getPosASL _x), _volume, _pitch, _range, 0, true];
    } forEach _live;
};
//short alarm sfx play for CBA alarm setting previewing
PHEN_ADP_fnc_previewAlarm = {
    params [["_soundClass", "", [""]]];

    _playing = (missionNamespace getVariable "PHEN_ADP_previewSoundId");
    if (!isNil "_playing") then { stopSound _playing };
    if (_soundClass isEqualTo "") exitWith {};

    _soundId = (playSoundUI [_soundClass, 1, 1, false, PHEN_ADP_ALARM_PREVIEW_OFFSET]);
    // systemChat "[PHEN_ADP] Previewing alarm sound";
    PHEN_ADP_previewSoundId = _soundId;

    _soundId spawn {
        uiSleep PHEN_ADP_ALARM_PREVIEW_TIME;
        //another one got picked in the meantime and already stopped this one
        if (PHEN_ADP_previewSoundId isNotEqualTo _this) exitWith {};
        // systemChat "[PHEN_ADP] stopping alarm sound";
        stopSound _this;
    };
};
//CBA settings menu PREVIEW eh stuff
PHEN_ADP_fnc_settingsMenuLoaded = {
    params [["_display", displayNull, [displayNull]]];

    //spawn, CBA builds menu at displayload
    [_display] spawn {
        params ["_display"];
        _ctrlAddonList = (_display displayCtrl 4312); //IDC_ADDONS_LIST
        if (isNull _ctrlAddonList) exitWith {};

        //A cat only builds its rows after it is selected, wait until CBA create em.
        _ctrlAddonList ctrlAddEventHandler ["LBSelChanged", {
            [(ctrlParent (_this select 0))] spawn PHEN_ADP_fnc_hookAlarmPreview;
        }];
        [_display] call PHEN_ADP_fnc_hookAlarmPreview;
    };
};

//LBSelChanged fnc
PHEN_ADP_fnc_hookAlarmPreview = {
    params [["_display", displayNull, [displayNull]]];
    if (isNull _display) exitWith {};

    _optionsGroups = (_display getVariable ["cba_settings_optionsGroups", createHashMap]);
    {
        _optionsGroup = _x;
        if !(_optionsGroup getVariable ["PHEN_ADP_previewHooked", false]) then {
            _optionsGroup setVariable ["PHEN_ADP_previewHooked", true];
            {
                _setting = (_x getVariable ["cba_settings_setting", ""]);
                if (_setting in PHEN_ADP_ALARM_SETTINGS) then { //FILTER setting to alarm dropdown ones
                    (_x controlsGroupCtrl 5110) ctrlAddEventHandler ["LBSelChanged", { //IDC_SETTING_LIST
                        params ["_ctrlList", "_index"];
                        //CBA locks this when it sets the dropdown itself
                        if (!isNil "cba_settings_lock") exitWith {};
                        _soundClass = ((_ctrlList getVariable ["cba_settings_lbData", []]) param [_index, ""]);
                        [_soundClass] call PHEN_ADP_fnc_previewAlarm;
                    }];
                };
            } forEach (_optionsGroup getVariable ["cba_settings_rows", []]);
        };
    } forEach (values _optionsGroups);
};

PHEN_ADP_fnc_setState = {
    params [["_turret", objNull, [objNull]], ["_key", "", [""]], ["_value", 0]];

    if (!isServer) exitWith {};
    if (isNull _turret) exitWith {};
    if !(_key in ["PHEN_ADP_mode", "PHEN_ADP_alarm", "PHEN_ADP_ignore"]) exitWith {};
    _isIgnore = (_key isEqualTo "PHEN_ADP_ignore");
    if ((_isIgnore) && { !(_value isEqualType []) }) exitWith {};
    if (_isIgnore) then { _value = (_value select { (_x isEqualType 0) }) };

    _turret setVariable [_key, _value, true];

    ["PHEN_ADP_stateChanged", [_turret]] call CBA_fnc_globalEvent;
};

PHEN_ADP_fnc_statusText = {
    params [["_turret", objNull, [objNull]], ["_action", "mode", [""]]];

    if (isNull _turret) exitWith {""};

    private _icon = ((typeOf _turret) call PHEN_ADP_fnc_getConfigSetup) get "icon";

    if (_action isEqualTo "alarm") exitWith {
        private _on = _turret getVariable ["PHEN_ADP_alarm", true];
        private _colour = PHEN_ADP_COLOR_OFF;
        private _label = localize "STR_PHEN_ADP_State_Off";
        if (_on) then {
            _colour = PHEN_ADP_COLOR_ON;
            _label = localize "STR_PHEN_ADP_State_On";
        };
        format [
            "<img image='%1' size='1' /> <t color='%2'>%3</t>   <t color='%4'>%5</t>",
            _icon, PHEN_ADP_COLOR_TITLE, localize "STR_PHEN_ADP_Action_Alarm", _colour, _label
        ]
    };

    private _mode = _turret getVariable ["PHEN_ADP_mode", 0];
    private _colour = PHEN_ADP_COLOR_ON;
    if (_mode isEqualTo 0) then {_colour = PHEN_ADP_COLOR_OFF};

    format [
        "<img image='%1' size='1' /> <t color='%2'>%3</t>   <t color='%4'>%5</t>",
        _icon, PHEN_ADP_COLOR_TITLE, localize "STR_PHEN_ADP_Action_AirDefense", _colour, (PHEN_ADP_MODE_NAMES select _mode)
    ]
};

//adds two scroll actions keeps ids so text can be rewritten later
PHEN_ADP_fnc_addActions = {
    params [["_turret", objNull, [objNull]]];

    if (!hasInterface) exitWith {};
    if (!PHEN_ADP_scrollActions) exitWith {};
    if (isNull _turret) exitWith {};
    //not the ids, BI vehicle respawn copies those off the dead turret on the host
    if ((_turret getVariable ["PHEN_ADP_actionsOn", objNull]) isEqualTo _turret) exitWith {};

    private _condition = "alive _target && {_target getVariable ['PHEN_ADP_registered', false]} && {!(_this in _target)}";

    private _modeId = _turret addAction [
        [_turret, "mode"] call PHEN_ADP_fnc_statusText,
        {
            params ["_target"];
            private _mode = ((_target getVariable ["PHEN_ADP_mode", 0]) + 1) % 4;
            ["PHEN_ADP_setState", [_target, "PHEN_ADP_mode", _mode]] call CBA_fnc_serverEvent;
        },
        nil, 6, false, true, "", _condition, PHEN_ADP_ACTION_DISTANCE
    ];

    private _alarmId = _turret addAction [
        [_turret, "alarm"] call PHEN_ADP_fnc_statusText,
        {
            params ["_target"];
            private _on = !(_target getVariable ["PHEN_ADP_alarm", true]);
            ["PHEN_ADP_setState", [_target, "PHEN_ADP_alarm", _on]] call CBA_fnc_serverEvent;
        },
        nil, 5, false, true, "", _condition, PHEN_ADP_ACTION_DISTANCE
    ];

    _turret setVariable ["PHEN_ADP_actionIds", [_modeId, _alarmId]];
    _turret setVariable ["PHEN_ADP_actionsOn", _turret];

    [{["PHEN_ADP_stateChanged", _this] call CBA_fnc_localEvent}, [_turret], 2] call CBA_fnc_waitAndExecute;
};
//zeus dialog OK, -1 leaves that one as is
PHEN_ADP_fnc_zeusApply = {
    params ["_values", "_args"];
    _args params ["_center", "_turret", ["_cats", []]];
    _values params ["_mode", "_alarm"];
    _typeValues = (_values select [2, (count _cats)]);
    _radius = (_values param [(2 + (count _cats)), 0]);

    _isArea = (isNull _turret);
    _turrets = [_turret];
    if (_isArea) then {
        _turrets = vehicles select { ((_x getVariable ["PHEN_ADP_registered", false]) && { ((_x distance2D _center) <= _radius) }) };
    };
    if (_turrets isEqualTo []) exitWith { ["STR_PHEN_ADP_Zeus_NoneFound"] call zen_common_fnc_showMessage };

    {
        if (_mode >= 0) then { ["PHEN_ADP_setState", [_x, "PHEN_ADP_mode", _mode]] call CBA_fnc_serverEvent };
        if (_alarm isEqualType true) then { ["PHEN_ADP_setState", [_x, "PHEN_ADP_alarm", _alarm]] call CBA_fnc_serverEvent };

        _airDefense = _x;
        _ignore = (_airDefense getVariable ["PHEN_ADP_ignore", []]);
        _newIgnore = +_ignore;
        {
            if (_x isEqualType true) then {
                _cat = (_cats select _forEachIndex);
                _newIgnore = (_newIgnore - [_cat]);
                if (!_x) then { _newIgnore pushBack _cat };
            };
        } forEach _typeValues;
        if (_newIgnore isNotEqualTo _ignore) then { ["PHEN_ADP_setState", [_airDefense, "PHEN_ADP_ignore", _newIgnore]] call CBA_fnc_serverEvent };
    } forEach _turrets;

    if (_isArea) then { ["STR_PHEN_ADP_Zeus_Done", (count _turrets)] call zen_common_fnc_showMessage };
};
PHEN_ADP_fnc_onRespawn = {
    params [["_turret", objNull, [objNull]], ["_wreck", objNull, [objNull]]];

    if (!isServer) exitWith {};
    if (isNull _turret) exitWith {};

    if (!isNull _wreck) then {
        {
            _saved = (_wreck getVariable _x);
            if (!isNil "_saved") then { _turret setVariable [_x, _saved] };
        } forEach (["PHEN_ADP_edenOn", "PHEN_ADP_edenMode", "PHEN_ADP_edenAlarm"] + (PHEN_ADP_THREAT_TYPES apply { (_x select 1) }));
    };

    [_turret] call PHEN_ADP_fnc_registerTurret;
    ["PHEN_ADP_addActions", [_turret]] call CBA_fnc_globalEvent;
}; //vehicle respawn compat

