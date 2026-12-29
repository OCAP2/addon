// FILE: CBA Settings

#include "script_component.hpp"
#include "XEH_prep.sqf"

GVAR(allSettings) = [
  // Section: Auto-Start Settings

  /*
    CBA Setting: OCAP_settings_autoStart
    Description:
      Automatically start OCAP recordings at session start. Default: true

    Setting Name:
      Auto Start Recording

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,autoStart),
    "CHECKBOX", // setting type
    [
      "Auto Start Recording", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Automatically start OCAP recordings at session start. Default: true"
    ],
    [COMPONENT_NAME, "Auto-start Settings"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    true, // default enabled
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    true // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_minPlayerCount
    Description:
      Auto-start will begin once this player count is reached. Default: 15

    Setting Name:
      Minimum Player Count

    Value Type:
      Number
  */
  [
    QEGVAR(settings,minPlayerCount),
    "SLIDER", // setting type
    [
      "Minimum Player Count", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Auto-start will begin once this player count is reached. Default: 15"
    ],
    [COMPONENT_NAME, "Auto-start Settings"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    [
        1, // min
        150, // max
        15, // default
        0, // trailing decimals
        false // percentage
    ], // data for this setting: [min, max, default, number of shown trailing decimals]
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_excludeHeadlessClientsFromAutoStart
    Description:
      Exclude headless clients when counting players for automatic recording start and restart. If disabled, headless clients alone can meet the threshold, including after an empty-server save. Default: true

    Setting Name:
      Exclude Headless Clients

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,excludeHeadlessClientsFromAutoStart),
    "CHECKBOX",
    [
      "Exclude Headless Clients",
      "Exclude headless clients when counting players for automatic recording start and restart. If disabled, headless clients alone can meet the threshold, including after an empty-server save. Default: true"
    ],
    [COMPONENT_NAME, "Auto-start Settings"],
    true,
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_autoRestartAfterEmpty
    Description:
      With Auto Start Recording enabled at mission initialization, automatically start a new recording after an empty-server auto-save once the minimum player count is reached again. Default: true

    Setting Name:
      Auto-Restart After Empty Server

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,autoRestartAfterEmpty),
    "CHECKBOX",
    [
      "Auto-Restart After Empty Server",
      "With Auto Start Recording enabled at mission initialization, automatically start a new recording after an empty-server auto-save once the minimum player count is reached again. Default: true"
    ],
    [COMPONENT_NAME, "Auto-start Settings"],
    true,
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_bufferPlayerConnectionEvents
    Description:
      Include currently connected human players at the first recorded frame. Connections and disconnections before recording are not retained. Default: true

    Setting Name:
      Include Connected Players at Recording Start

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,bufferPlayerConnectionEvents),
    "CHECKBOX",
    [
      "Include Connected Players at Recording Start",
      "Include currently connected human players at the first recorded frame. Connections and disconnections before recording are not retained. Default: true"
    ],
    [COMPONENT_NAME, "Auto-start Settings"],
    true,
    true,
    {},
    false
  ],


  // Section: Core

  /*
    CBA Setting: OCAP_settings_frameCaptureDelay
    Description:
      Positioning, medical status, and crew states of units and vehicles will be captured every X amount of seconds. Default: 1

    Setting Name:
      Frame Capture Delay

    Value Type:
      Number
  */
  [
    QEGVAR(settings,frameCaptureDelay),
    "SLIDER", // setting type
    [
      "Frame Capture Delay", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Positioning, medical status, and crew states of units and vehicles will be captured every X amount of seconds. Default: 1"
    ],
    [COMPONENT_NAME, "Core"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    [
        0.10, // min
        10, // max
        1, // default
        2, // trailing decimals
        false // percentage
    ], // data for this setting: [min, max, default, number of shown trailing decimals]
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    true // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_preferACEUnconscious
    Description:
      If true, will check ACE3 medical status on units. If false, or ACE3 isn't loaded, fall back to vanilla. Default: true

    Setting Name:
      Use ACE3 Medical

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,preferACEUnconscious),
    "CHECKBOX", // setting type
    [
      "Use ACE3 Medical", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "If true, will check ACE3 medical status on units. If false, or ACE3 isn't loaded, fall back to vanilla. Default: true"
    ],
    [COMPONENT_NAME, "Core"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    true, // default enabled
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],





  // Section: Exclusions

  /*
    CBA Setting: OCAP_settings_excludeClassFromRecord
    Description:
      Array of object classnames that should be excluded from recording. Use single quotes! Default: ['ACE_friesAnchorBar', 'WeaponHolderSimulated']

    Setting Name:
      Classnames to Exclude

    Value Type:
      Stringified Array

    Example:
      > "['ACE_friesAnchorBar']"
  */
  [
    QEGVAR(settings,excludeClassFromRecord),
    "EDITBOX", // setting type
    [
      "Classnames to Exclude", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Array of object classnames that should be excluded from recording. Use single quotes! Default: ['ACE_friesAnchorBar', 'WeaponHolderSimulated']"
    ],
    [COMPONENT_NAME, "Exclusions"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    "['ACE_friesAnchorBar','WeaponHolderSimulated']", // default string value
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_excludeKindFromRecord
    Description:
      Array of classnames which, along with all child classes, should be excluded from recording. Use single quotes! Default: []

    Setting Name:
      Object KindOfs to Exclude

    Value Type:
      Stringified Array

    Example:
      > "['WeaponHolder']"
  */
  [
    QEGVAR(settings,excludeKindFromRecord),
    "EDITBOX", // setting type
    [
      "Object KindOfs to Exclude", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Array of classnames which, along with all child classes, should be excluded from recording. Use single quotes! Default: []"
    ],
    [COMPONENT_NAME, "Exclusions"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    "['WeaponHolder']", // default string value
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_excludeMarkerFromRecord
    Description:
      Array of prefixes. Any markers matching these prefixes will be excluded from recording. Use single quotes! Default: ['SystemMarker_','ACE_BFT_','RscAttribute']

    Setting Name:
      Marker Prefixes To Exclude

    Value Type:
      Stringified Array

    Example:
      > "['SystemMarker_','ACE_BFT_','RscAttribute']"
  */
  [
    QEGVAR(settings,excludeMarkerFromRecord),
    "EDITBOX", // setting type
    [
      "Marker Prefixes to Exclude", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Array of prefixes. Any markers matching these prefixes will be excluded from recording. Use single quotes! Default: ['SystemMarker_','ACE_BFT_','RscAttribute']"
    ],
    [COMPONENT_NAME, "Exclusions"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    "['SystemMarker_','ACE_BFT_','RscAttribute']", // default string value
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_excludeMarkerTypeFromRecord
    Description:
      Array of marker type classnames to exclude from recording. Use single quotes. Read at mission initialization. Default: []

    Setting Name:
      Marker Types To Exclude

    Value Type:
      Stringified Array

    Example:
      > "['Empty']"
  */
  [
    QEGVAR(settings,excludeMarkerTypeFromRecord),
    "EDITBOX", // setting type
    [
      "Marker Types to Exclude", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Array of marker type classnames to exclude from recording. Use single quotes. Changes apply on the next mission. Default: []"
    ],
    [COMPONENT_NAME, "Exclusions"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    "[]", // default string value
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_excludeVarNameFromRecord
    Description:
      Array of editor variable names (vehicleVarName). Any unit or vehicle whose variable name matches will be excluded from recording. Matching is case-insensitive. Use single quotes! Default: []

    Setting Name:
      Variable Names to Exclude

    Value Type:
      Stringified Array

    Example:
      > "['hideout_1','cache_west']"
  */
  [
    QEGVAR(settings,excludeVarNameFromRecord),
    "EDITBOX", // setting type
    [
      "Variable Names to Exclude", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Array of editor variable names (vehicleVarName) to exclude from recording. Case-insensitive. Use single quotes! Default: []"
    ],
    [COMPONENT_NAME, "Exclusions"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    "[]", // default string value
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  // Section: Extra Tracking

  /*
    CBA Setting: OCAP_settings_includeSteamIdInPlayerConnectionEvents
    Description:
      Include the player's Steam ID as the fourth value in connected and disconnected events. Default: true

    Setting Name:
      Include Steam ID in Connection Events

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,includeSteamIdInPlayerConnectionEvents),
    "CHECKBOX",
    [
      "Include Steam ID in Connection Events",
      "Include the player's Steam ID as the fourth value in connected and disconnected events: [frame, action, name, id]. Default: true"
    ],
    [COMPONENT_NAME, "Extra Tracking"],
    true,
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_trackMissionStructures
    Description:
      Track Eden editor and Zeus placed static structures (buildings, bunkers, walls, fortifications) for 3D replay. Default: true

    Setting Name:
      Enable Mission Structure Tracking

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,trackMissionStructures),
    "CHECKBOX",
    [
      "Enable Mission Structure Tracking",
      "Track Eden editor and Zeus placed static structures (buildings, bunkers, walls, fortifications) for 3D replay. Default: true"
    ],
    [COMPONENT_NAME, "Extra Tracking"],
    true,
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_trackLasers
    Description:
      Track active handheld and vehicle laser designators, beam endpoints, and ACE3 laser codes for 2D/3D replay. Default: true

    Setting Name:
      Enable Laser Designator Tracking

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,trackLasers),
    "CHECKBOX",
    [
      "Enable Laser Designator Tracking",
      "Track active handheld and vehicle laser designators, beam endpoints, and ACE3 laser codes for 2D/3D replay. Default: true"
    ],
    [COMPONENT_NAME, "Extra Tracking"],
    true,
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_trackTickets
    Description:
      Will track respawn ticket counts for missionNamespace and each playable faction every 30th frame. Default: true

    Setting Name:
      Enable Ticket Tracking

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,trackTickets),
    "CHECKBOX", // setting type
    [
      "Enable Ticket Tracking", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Will track respawn ticket counts for missionNamespace and each playable faction every 30th frame. Default: true"
    ],
    [COMPONENT_NAME, "Extra Tracking"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    true, // default enabled
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_trackTimes
    Description:
      Will continuously track in-game world time during a mission. Useful for accelerated/skipped time scenarios. Default: false

    Setting Name:
      Enable Mission Time Tracking

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,trackTimes),
    "CHECKBOX", // setting type
    [
      "Enable Mission Time Tracking", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Will continuously track in-game world time during a mission. Useful for accelerated/skipped time scenarios. Default: false"
    ],
    [COMPONENT_NAME, "Extra Tracking"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    false, // default enabled
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_trackTimeInterval
    Description:
      If <OCAP_settings_trackTimes> is enabled, it will be checked every X capture frames. Default: 10

    Setting Name:
      Mission Time Tracking Interval

    Value Type:
      Number
  */
  [
    QEGVAR(settings,trackTimeInterval),
    "SLIDER", // setting type
    [
      "Mission Time Tracking Interval", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "If time tracking is enabled, it will be checked every X capture frames. Default: 10"
    ],
    [COMPONENT_NAME, "Extra Tracking"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    [
        5, // min
        25, // max
        10, // default
        0, // trailing decimals
        false // percentage
    ], // data for this setting: [min, max, default, number of shown trailing decimals]
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_trackSectors
    Description:
      Automatically record sector capture events when ModuleSector_F ownership changes. Default: true

    Setting Name:
      Enable Sector Capture Tracking

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,trackSectors),
    "CHECKBOX",
    [
      "Enable Sector Capture Tracking",
      "Automatically record sector capture events when ModuleSector_F ownership changes. Default: true"
    ],
    [COMPONENT_NAME, "Extra Tracking"],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackPlayerInventory),
    "CHECKBOX",
    [LSTRING(Settings_TrackPlayerInventory), LSTRING(Settings_TrackPlayerInventory_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,playerInventoryInterval),
    "SLIDER",
    [LSTRING(Settings_PlayerInventoryInterval), LSTRING(Settings_PlayerInventoryInterval_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    [10, 1800, 120, 0, false],
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackPlayerInventoryOnDeath),
    "CHECKBOX",
    [LSTRING(Settings_TrackPlayerInventoryOnDeath), LSTRING(Settings_TrackPlayerInventoryOnDeath_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackPlayerTraits),
    "CHECKBOX",
    [LSTRING(Settings_TrackPlayerTraits), LSTRING(Settings_TrackPlayerTraits_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackPlayerMedical),
    "CHECKBOX",
    [LSTRING(Settings_TrackPlayerMedical), LSTRING(Settings_TrackPlayerMedical_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,playerMedicalInterval),
    "SLIDER",
    [LSTRING(Settings_PlayerMedicalInterval), LSTRING(Settings_PlayerMedicalInterval_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    [5, 300, 60, 0, false],
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,playerMedicalCriticalInterval),
    "SLIDER",
    [LSTRING(Settings_PlayerMedicalCriticalInterval), LSTRING(Settings_PlayerMedicalCriticalInterval_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    [1, 120, 10, 0, false],
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackPlayerStamina),
    "CHECKBOX",
    [LSTRING(Settings_TrackPlayerStamina), LSTRING(Settings_TrackPlayerStamina_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,playerStaminaInterval),
    "SLIDER",
    [LSTRING(Settings_PlayerStaminaInterval), LSTRING(Settings_PlayerStaminaInterval_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    [5, 300, 30, 0, false],
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackPlayerRadio),
    "CHECKBOX",
    [LSTRING(Settings_TrackPlayerRadio), LSTRING(Settings_TrackPlayerRadio_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,playerRadioInterval),
    "SLIDER",
    [LSTRING(Settings_PlayerRadioInterval), LSTRING(Settings_PlayerRadioInterval_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    [10, 1800, 120, 0, false],
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackPlayerSnapshotDiffs),
    "CHECKBOX",
    [LSTRING(Settings_TrackPlayerSnapshotDiffs), LSTRING(Settings_TrackPlayerSnapshotDiffs_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,radioShortRangeMeters),
    "SLIDER",
    [LSTRING(Settings_RadioShortRangeMeters), LSTRING(Settings_RadioShortRangeMeters_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    [100, 20000, 5000, 0, false],
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,radioLongRangeMeters),
    "SLIDER",
    [LSTRING(Settings_RadioLongRangeMeters), LSTRING(Settings_RadioLongRangeMeters_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_PlayerDetail)],
    [1000, 100000, 20000, 0, false],
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackServerFps),
    "CHECKBOX",
    [LSTRING(Settings_TrackServerFps), LSTRING(Settings_TrackServerFps_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_ServerPerformance)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackWeather),
    "CHECKBOX",
    [LSTRING(Settings_TrackWeather), LSTRING(Settings_TrackWeather_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Weather)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackZeus),
    "CHECKBOX",
    [LSTRING(Settings_TrackZeus), LSTRING(Settings_TrackZeus_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Zeus)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,zeusCameraInterval),
    "SLIDER",
    [LSTRING(Settings_ZeusCameraInterval), LSTRING(Settings_ZeusCameraInterval_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Zeus)],
    [0.25, 10, 1, 1, false],
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackZeusPings),
    "CHECKBOX",
    [LSTRING(Settings_TrackZeusPings), LSTRING(Settings_TrackZeusPings_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Zeus)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,trackZeusModules),
    "CHECKBOX",
    [LSTRING(Settings_TrackZeusModules), LSTRING(Settings_TrackZeusModules_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Zeus)],
    true,
    true,
    {},
    false
  ],

  [
    QEGVAR(settings,zeusPingMinInterval),
    "SLIDER",
    [LSTRING(Settings_ZeusPingMinInterval), LSTRING(Settings_ZeusPingMinInterval_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Zeus)],
    [0, 10, 2, 1, false],
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_trackTrenches
    Description:
      Records ACE3 and GRAD trenches as placed objects once they are fully dug,
      so they appear on the playback map as an oriented icon labelled with the
      trench type, who dug it, and the mission time. Has no effect when ACE
      trenches is not loaded. Default: Yes

    Setting Name:
      Track Trenches

    Value Type: Boolean
  */
  [
    QEGVAR(settings,trackTrenches),
    "CHECKBOX",
    [LSTRING(Settings_TrackTrenches), LSTRING(Settings_TrackTrenches_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Trenches)],
    true,
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_trackExplosions
    Description:
      Records every detonation big enough to matter as an `explosion` event
      carrying the blast radius read from CfgAmmo, so playback can draw the area
      a shell or charge actually covered instead of a bare impact dot.
      Default: Yes

    Setting Name:
      Track Explosions

    Value Type: Boolean
  */
  [
    QEGVAR(settings,trackExplosions),
    "CHECKBOX",
    [LSTRING(Settings_TrackExplosions), LSTRING(Settings_TrackExplosions_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Explosions)],
    true,
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_explosionMinRadius
    Description:
      Smallest blast radius worth recording, in metres. This is what keeps a
      30 mm HE burst from writing an event per round while still catching hand
      grenades, which sit around 5 m. Default: 2

    Setting Name:
      Minimum Explosion Radius

    Value Type: Number
  */
  [
    QEGVAR(settings,explosionMinRadius),
    "SLIDER",
    [LSTRING(Settings_ExplosionMinRadius), LSTRING(Settings_ExplosionMinRadius_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Explosions)],
    [0, 50, 2, 1, false],
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_trackServicing
    Description:
      Records vehicles being repaired, refuelled and rearmed. Repair and refuel
      are detected from the vehicle's own synced state, so they work with ACE,
      vanilla support vehicles and Zeus alike; rearm needs ACE Rearm, which is
      the only source that reports turret ammo to the server. Default: Yes

    Setting Name:
      Track Vehicle Servicing

    Value Type: Boolean
  */
  [
    QEGVAR(settings,trackServicing),
    "CHECKBOX",
    [LSTRING(Settings_TrackServicing), LSTRING(Settings_TrackServicing_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Support)],
    true,
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_serviceSampleInterval
    Description:
      How often vehicle fuel and damage are sampled, in seconds. A longer
      interval costs less and still catches the job, because each repair or
      refuel is written as one event spanning the whole thing rather than one
      per sample. Default: 5

    Setting Name:
      Servicing Sample Interval

    Value Type: Number
  */
  [
    QEGVAR(settings,serviceSampleInterval),
    "SLIDER",
    [LSTRING(Settings_ServiceSampleInterval), LSTRING(Settings_ServiceSampleInterval_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Support)],
    [1, 60, 5, 0, false],
    true,
    {},
    false
  ],

  /*
    CBA Setting: OCAP_settings_trackConstructions
    Description:
      Records ACE3 Fortify placements as labelled map objects, and static
      weapons assembled from bags or taken apart again as events pointing at the
      gun's own entity record. Default: Yes

    Setting Name:
      Track Fortifications and Static Weapons

    Value Type: Boolean
  */
  [
    QEGVAR(settings,trackConstructions),
    "CHECKBOX",
    [LSTRING(Settings_TrackConstructions), LSTRING(Settings_TrackConstructions_Desc)],
    [COMPONENT_NAME, LSTRING(Settings_Category_Support)],
    true,
    true,
    {},
    false
  ],



  // Section: Save/Export Settings

  /*
    CBA Setting: OCAP_settings_saveTag
    Description:
      If not overriden by the <OCAP_exportData> CBA event or if a mission is auto-saved, this will be used to categorize and filter the recording in the database and web list of missions.

    Setting Name:
      Mission Type Tag

    Value Type:
      String
  */
  [
    QEGVAR(settings,saveTag),
    "EDITBOX", // setting type
    [
      "Mission Type Tag", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "If not overriden by the exportData CBA event or if a mission is auto-saved, this will be used to categorize and filter the recording in the database and web list of missions."
    ],
    [COMPONENT_NAME, "Save/Export Settings"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    "TvT", // default string value
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_saveMissionEnded
    Description:
      If true, automatically save and export the mission when the MPEnded event fires. Default: true

    Setting Name:
      Auto-save on MPEnded Event

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,saveMissionEnded),
    "CHECKBOX", // setting type
    [
      "Auto-save on MPEnded Event", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "If true, automatically save and export the mission when the MPEnded event fires, or discard a recording shorter than the required duration to save. Default: true"
    ],
    [COMPONENT_NAME, "Save/Export Settings"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    true, // default enabled
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_saveOnEmpty
    Description:
      Will automatically save recording when there are 0 players on the server and existing data accounts for more time than the minimum save duration setting. Default: true

    Setting Name:
      Auto-Save When No Players

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,saveOnEmpty),
    "CHECKBOX", // setting type
    [
      "Auto-Save When No Players", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "Will automatically save recording when there are 0 players on the server and existing data accounts for more time than the minimum save duration setting. Default: true"
    ],
    [COMPONENT_NAME, "Save/Export Settings"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    true, // default enabled
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    false // requires restart to apply
  ],

  /*
    CBA Setting: OCAP_settings_minMissionTime
    Description:
      A recording must be at least this long (in minutes) to auto-save. With <OCAP_settings_saveMissionEnded>, a shorter recording is discarded when the mission ends, so storage that already holds it (such as the websocket storage) drops it. The websocket storage also drops a shorter recording the game moves on from without saving it, e.g. after #missions or #restart. Calling an <OCAP_exportData> CBA server event will override this restriction. Default: 20

    Setting Name:
      Required Duration to Sav

    Value Type:
      Boolean
  */
  [
    QEGVAR(settings,minMissionTime),
    "SLIDER", // setting type
    [
      "Required Duration to Save", // Pretty name shown inside the ingame settings menu. Can be stringtable entry.
      "A recording must be at least this long (in minutes) to auto-save. With auto-save on MPEnded, a shorter recording is discarded when the mission ends. With websocket storage, so is a shorter one left by #missions or #restart. Calling an 'ocap_exportData' CBA server event will override this restriction. Default: 20"
    ],
    [COMPONENT_NAME, "Save/Export Settings"], // Pretty name of the category where the setting can be found. Can be stringtable entry.
    [
        1, // min
        120, // max
        20, // default
        0, // trailing decimals
        false // percentage
    ], // data for this setting: [min, max, default, number of shown trailing decimals]
    true, // "_isGlobal" flag. Set this to true to always have this setting synchronized between all clients in multiplayer
    {}, // function that will be executed once on mission start and every time the setting is changed.
    true // requires restart to apply
  ]
];

{
  _x call CBA_fnc_addSetting;
} forEach GVAR(allSettings);

ADDON = true;
