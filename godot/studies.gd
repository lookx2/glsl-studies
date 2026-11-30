extends Control

const SCULPT := {
	"01 · Terraced terrain": "res://shaders/sculpt/01_terrace.gdshader",
	"02 · Polished terrazzo": "res://shaders/sculpt/02_polish.gdshader",
	"03 · Impact crater": "res://shaders/sculpt/03_crater.gdshader",
	"04 · Mud cracks": "res://shaders/sculpt/04_mudcrack.gdshader",
	"05 · Hammered copper": "res://shaders/sculpt/05_hammered.gdshader",
	"06 · Overlapping scales": "res://shaders/sculpt/06_scales.gdshader",
	"07 · Diamond knurling": "res://shaders/sculpt/07_knurl.gdshader",
	"08 · Panel seams": "res://shaders/sculpt/08_panels.gdshader",
	"09 · Layered stone": "res://shaders/sculpt/09_strata.gdshader",
	"10 · Woven denim": "res://shaders/sculpt/10_weave.gdshader",
	"11 · Clay strips": "res://shaders/sculpt/11_claystrips.gdshader",
	"12 · Faceted gold": "res://shaders/sculpt/12_facetnoise.gdshader",
	"13 · Chiseled edges": "res://shaders/sculpt/13_chiseledge.gdshader",
	"14 · Trimmed facets": "res://shaders/sculpt/14_trimfacet.gdshader",
	"15 · Fracture": "res://shaders/sculpt/15_fracture.gdshader",
	"16 · Engraved grooves": "res://shaders/sculpt/16_damgroove.gdshader",
	"17 · Weld bead": "res://shaders/sculpt/17_weldbead.gdshader",
	"18 · Peeling paint": "res://shaders/sculpt/18_peellayer.gdshader",
	"19 · Gyroid infill": "res://shaders/sculpt/19_gyroidinfill.gdshader",
	"20 · Gathered satin": "res://shaders/sculpt/20_wrinkle.gdshader",
	"21 · Selected-edge chamfer and fillet": "res://shaders/sculpt/21_edge_finish.gdshader",
	"22 · Local planar scrape": "res://shaders/sculpt/22_local_scrape.gdshader",
	"23 · Profiled engraving": "res://shaders/sculpt/23_profile_engrave.gdshader",
	"24 · Outline emboss and deboss": "res://shaders/sculpt/24_outline_stamp.gdshader",
	"25 · Stepped pocket": "res://shaders/sculpt/25_stepped_pocket.gdshader",
	"26 · Fitted inlay": "res://shaders/sculpt/26_fitted_inlay.gdshader",
	"27 · Pinch and crease": "res://shaders/sculpt/27_pinch_crease.gdshader",
	"28 · Directional scallop gouge": "res://shaders/sculpt/28_scallop_gouge.gdshader",
}
const GINKGO := "res://shaders/ginkgo.gdshader"
const COLLECTIONS := {
	"Sculpt": SCULPT,
	"Terrain · Series I": {
		"01 · Glaciated alpine valley": "res://shaders/terrain/01_glacial_trough.gdshader",
		"02 · Wind-shaped dune sea": "res://shaders/terrain/02_dune_sea.gdshader",
		"03 · Layered sandstone canyon": "res://shaders/terrain/03_bedded_canyon.gdshader",
		"04 · Clay badlands": "res://shaders/terrain/04_clay_badlands.gdshader",
		"05 · Volcanic basalt coast": "res://shaders/terrain/05_basalt_headland.gdshader",
		"06 · Tropical tower karst": "res://shaders/terrain/06_tower_karst.gdshader",
		"07 · Braided glacial outwash": "res://shaders/terrain/07_braided_outwash.gdshader",
		"08 · Tidal salt marsh": "res://shaders/terrain/08_tidal_marsh.gdshader",
		"09 · Deglaciated granite slab and tarn": "res://shaders/terrain/09_granite_tarn.gdshader",
		"10 · Periglacial tundra": "res://shaders/terrain/10_polygon_tundra.gdshader",
	},
	"Terrain · Series II": {
		"11 · Meteorite impact crater": "res://shaders/terrain/11_impact_crater.gdshader",
		"12 · Folded sedimentary hogbacks": "res://shaders/terrain/12_folded_hogbacks.gdshader",
		"13 · Breached cinder cone and lava field": "res://shaders/terrain/13_scoria_breach.gdshader",
		"14 · Tropical coral atoll": "res://shaders/terrain/14_reef_pass.gdshader",
		"15 · Evaporite salar": "res://shaders/terrain/15_evaporite_salar.gdshader",
		"16 · Wind-eroded yardangs": "res://shaders/terrain/16_yardang_corridor.gdshader",
		"17 · Geothermal sinter terraces": "res://shaders/terrain/17_sinter_steps.gdshader",
		"18 · Submarine hydrothermal vents": "res://shaders/terrain/18_sulfide_vents.gdshader",
		"19 · Faulted rift escarpment": "res://shaders/terrain/19_rift_front.gdshader",
		"20 · Rock-avalanche runout": "res://shaders/terrain/20_avalanche_runout.gdshader",
	},
	"Terrain · Series III · Four seasons": {
		"21 · Spring chalk downs": "res://shaders/terrain/21_chalk_coombes.gdshader",
		"22 · Spring prairie potholes": "res://shaders/terrain/22_prairie_potholes.gdshader",
		"23 · Summer coastal redwood ravine": "res://shaders/terrain/23_redwood_ravine.gdshader",
		"24 · Summer tepui cloud forest": "res://shaders/terrain/24_tepui_cloud_forest.gdshader",
		"25 · Summer lateritic savanna": "res://shaders/terrain/25_lateritic_savanna.gdshader",
		"26 · Autumn drumlin country": "res://shaders/terrain/26_autumn_drumlins.gdshader",
		"27 · Autumn birch and peat upland": "res://shaders/terrain/27_birch_peat_upland.gdshader",
		"28 · Winter corniced ridge": "res://shaders/terrain/28_corniced_ridge.gdshader",
		"29 · Winter spruce basin and frozen lake": "res://shaders/terrain/29_spruce_ice_lake.gdshader",
		"30 · Winter sea-ice pressure ridge": "res://shaders/terrain/30_pressure_ice.gdshader",
	},
	"Volume · Series I": {
		"01 · Backlit cumulus": "res://shaders/volumes/01_backlit_cumulus.gdshader",
		"02 · Self shadowed plume": "res://shaders/volumes/02_self_shadowed_plume.gdshader",
		"03 · Moving oculus": "res://shaders/volumes/03_moving_oculus.gdshader",
		"04 · Valley inversion": "res://shaders/volumes/04_valley_inversion.gdshader",
		"05 · Vortex ring": "res://shaders/volumes/05_vortex_ring.gdshader",
		"06 · Slatted window": "res://shaders/volumes/06_slatted_window.gdshader",
		"07 · Sweeping searchlight": "res://shaders/volumes/07_sweeping_searchlight.gdshader",
		"08 · Dust devil": "res://shaders/volumes/08_dust_devil.gdshader",
		"09 · Underwater shimmer": "res://shaders/volumes/09_underwater_shimmer.gdshader",
		"10 · Eclipse shadow": "res://shaders/volumes/10_eclipse_shadow.gdshader",
	},
	"Volume · Series II": {
		"11 · Crossed aerosol beams": "res://shaders/volumes/11_crossed_aerosol_beams.gdshader",
		"12 · Chromatic extinction cells": "res://shaders/volumes/12_chromatic_extinction_cells.gdshader",
		"13 · Auroral curtain": "res://shaders/volumes/13_auroral_curtain.gdshader",
		"14 · Soot flame": "res://shaders/volumes/14_soot_flame.gdshader",
		"15 · Twilight limb": "res://shaders/volumes/15_twilight_limb.gdshader",
		"16 · Laser sheet billows": "res://shaders/volumes/16_laser_sheet_billows.gdshader",
		"17 · Embedded lantern": "res://shaders/volumes/17_embedded_lantern.gdshader",
		"18 · Mist against backdrop": "res://shaders/volumes/18_mist_against_backdrop.gdshader",
		"19 · Shock cells": "res://shaders/volumes/19_shock_cells.gdshader",
		"20 · Second scatter cloud": "res://shaders/volumes/20_second_scatter_cloud.gdshader",
	},
	"Volume · Series III": {
		"21 · Dust sheet echo": "res://shaders/volumes/21_dust_sheet_echo.gdshader",
		"22 · Two deck lidar": "res://shaders/volumes/22_two_deck_lidar.gdshader",
		"23 · Range gated fog": "res://shaders/volumes/23_range_gated_fog.gdshader",
		"24 · Pulsating dust cavity": "res://shaders/volumes/24_pulsating_dust_cavity.gdshader",
		"25 · Fluorescent dye": "res://shaders/volumes/25_fluorescent_dye.gdshader",
		"26 · Bioluminescent wake": "res://shaders/volumes/26_bioluminescent_wake.gdshader",
		"27 · Diver colour chart": "res://shaders/volumes/27_diver_colour_chart.gdshader",
		"28 · Off axis strobe": "res://shaders/volumes/28_off_axis_strobe.gdshader",
		"29 · Cirrus ice halo": "res://shaders/volumes/29_cirrus_ice_halo.gdshader",
		"30 · Plate crystal sundogs": "res://shaders/volumes/30_plate_crystal_sundogs.gdshader",
		"31 · Ice plate light pillar": "res://shaders/volumes/31_ice_plate_light_pillar.gdshader",
		"32 · Lunar corona": "res://shaders/volumes/32_lunar_corona.gdshader",
		"33 · Aircraft glory": "res://shaders/volumes/33_aircraft_glory.gdshader",
		"34 · Fogbow to rainbow": "res://shaders/volumes/34_fogbow_to_rainbow.gdshader",
		"35 · Polarized skylight": "res://shaders/volumes/35_polarized_skylight.gdshader",
		"36 · Milk pencil beam": "res://shaders/volumes/36_milk_pencil_beam.gdshader",
		"37 · Marble relief": "res://shaders/volumes/37_marble_relief.gdshader",
		"38 · Nebula pair": "res://shaders/volumes/38_nebula_pair.gdshader",
		"39 · Zodiacal dust disk": "res://shaders/volumes/39_zodiacal_dust_disk.gdshader",
		"40 · Night limb airglow": "res://shaders/volumes/40_night_limb_airglow.gdshader",
	},
	"Materials": {
		"01 · Jay feather": "res://shaders/gallery/materials/01_feather.gdshader",
		"02 · Silk brocade": "res://shaders/gallery/materials/02_brocade.gdshader",
		"04 · Gelatin mould": "res://shaders/gallery/materials/04_jelly.gdshader",
		"05 · Ruby grapefruit": "res://shaders/gallery/materials/05_citrus.gdshader",
		"06 · Soap film": "res://shaders/gallery/materials/06_thinfilm.gdshader",
		"07 · Wood end grain": "res://shaders/gallery/materials/07_endgrain.gdshader",
		"08 · Ferrofluid": "res://shaders/gallery/materials/08_ferrofluid.gdshader",
		"09 · Frost dendrite": "res://shaders/gallery/materials/09_frost.gdshader",
		"10 · Opal": "res://shaders/gallery/materials/10_opal.gdshader",
		"11 · Paper honeycomb": "res://shaders/gallery/materials/11_honeycomb.gdshader",
		"12 · Kelp ribbon": "res://shaders/gallery/materials/12_kelp.gdshader",
		"13 · Staghorn coral": "res://shaders/gallery/materials/13_coral.gdshader",
		"14 · Candle wax": "res://shaders/gallery/materials/14_wax.gdshader",
		"15 · Tooled leather": "res://shaders/gallery/materials/15_leather.gdshader",
		"16 · Succulent rosette": "res://shaders/gallery/materials/16_rosette.gdshader",
		"17 · Amber syrup coil": "res://shaders/gallery/materials/17_coiling.gdshader",
		"18 · Dew on lotus": "res://shaders/gallery/materials/18_dew.gdshader",
		"19 · Damascus steel": "res://shaders/gallery/materials/19_damascus.gdshader",
		"20 · Mushroom gills": "res://shaders/gallery/materials/20_gills.gdshader",
	},
	"Fur": {
		"01 · Zebra flank": "res://shaders/gallery/fur/01_zebra_flank.gdshader",
		"02 · Rex rabbit flank": "res://shaders/gallery/fur/02_rex_rabbit_flank.gdshader",
		"03 · Merino sheep fleece": "res://shaders/gallery/fur/03_merino_sheep_fleece.gdshader",
		"04 · Red fox brush": "res://shaders/gallery/fur/04_red_fox_brush.gdshader",
		"05 · Lion mane": "res://shaders/gallery/fur/05_lion_mane.gdshader",
		"06 · Musk ox skirt": "res://shaders/gallery/fur/06_musk_ox_skirt.gdshader",
		"07 · Wild boar shoulder": "res://shaders/gallery/fur/07_wild_boar_shoulder.gdshader",
		"08 · Sea otter coat": "res://shaders/gallery/fur/08_sea_otter_coat.gdshader",
		"09 · Polar bear coat": "res://shaders/gallery/fur/09_polar_bear_coat.gdshader",
		"10 · North American porcupine": "res://shaders/gallery/fur/10_porcupine_quills_fur.gdshader",
	},
	"Fibres": {
		"01 · Milkweed seed tuft": "res://shaders/gallery/fibres/01_milkweed_seed.gdshader",
		"02 · Dew on spider web": "res://shaders/gallery/fibres/02_spider_web_dew.gdshader",
		"03 · Translucent silk membrane": "res://shaders/gallery/fibres/03_silk_membrane.gdshader",
		"04 · Torn paper edge": "res://shaders/gallery/fibres/04_torn_paper_edge.gdshader",
		"05 · Bent glass-fibre bundle": "res://shaders/gallery/fibres/05_glass_fibre_bundle.gdshader",
		"06 · Copper wire wool": "res://shaders/gallery/fibres/06_copper_wire_wool.gdshader",
		"07 · Splayed carbon-fibre tow": "res://shaders/gallery/fibres/07_carbon_fibre_tow.gdshader",
		"08 · Dry grass awns": "res://shaders/gallery/fibres/08_dry_grass_awns.gdshader",
		"09 · Frayed hemp rope end": "res://shaders/gallery/fibres/09_hemp_rope_end.gdshader",
		"10 · Hyphal mat": "res://shaders/gallery/fibres/10_hyphal_mat.gdshader",
	},
	"Leaves": {
		"Ginkgo leaf": "res://shaders/ginkgo.gdshader",
		"02 · Japanese maple": "res://shaders/gallery/leaves/02_japanese_maple.gdshader",
		"03 · English oak": "res://shaders/gallery/leaves/03_english_oak.gdshader",
		"04 · Mature Monstera": "res://shaders/gallery/leaves/04_monstera.gdshader",
		"05 · Lotus": "res://shaders/gallery/leaves/05_lotus.gdshader",
		"06 · Southern magnolia": "res://shaders/gallery/leaves/06_southern_magnolia.gdshader",
		"07 · Fern frond": "res://shaders/gallery/leaves/07_fern_frond.gdshader",
		"08 · Olive": "res://shaders/gallery/leaves/08_olive.gdshader",
		"09 · Pine needle fascicle": "res://shaders/gallery/leaves/09_pine_fascicle.gdshader",
		"10 · Grass blade": "res://shaders/gallery/leaves/10_grass_blade.gdshader",
	},
	"Glass and liquid interfaces": {
		"01 · Half filled tumbler": "res://shaders/gallery/interfaces/01_half_filled_tumbler.gdshader",
		"02 · Oil over water": "res://shaders/gallery/interfaces/02_oil_over_water.gdshader",
		"03 · Entrained bubbles": "res://shaders/gallery/interfaces/03_entrained_bubbles.gdshader",
		"04 · Fluted crystal": "res://shaders/gallery/interfaces/04_fluted_crystal.gdshader",
		"05 · Submerged lens": "res://shaders/gallery/interfaces/05_submerged_lens.gdshader",
		"06 · Inverted air bell": "res://shaders/gallery/interfaces/06_inverted_air_bell.gdshader",
		"07 · Dye cuvette": "res://shaders/gallery/interfaces/07_dye_cuvette.gdshader",
		"08 · Ripple dish": "res://shaders/gallery/interfaces/08_ripple_dish.gdshader",
		"09 · Pendant drop": "res://shaders/gallery/interfaces/09_pendant_drop.gdshader",
		"10 · Dispersive prism": "res://shaders/gallery/interfaces/10_dispersive_prism.gdshader",
	},
	"Mechanical": {
		"Interleaved hinge": "res://shaders/hinge.gdshader",
		"02 · Involute gear pair": "res://shaders/gallery/mechanical/02_involute_gear_pair.gdshader",
		"03 · Ratchet and pawl": "res://shaders/gallery/mechanical/03_ratchet_and_pawl.gdshader",
		"04 · Roller-chain links": "res://shaders/gallery/mechanical/04_roller_chain_links.gdshader",
		"05 · Toothed timing belt": "res://shaders/gallery/mechanical/05_toothed_timing_belt.gdshader",
		"06 · Closed-end compression spring": "res://shaders/gallery/mechanical/06_closed_end_compression_spring.gdshader",
		"07 · Caged ball bearing": "res://shaders/gallery/mechanical/07_caged_ball_bearing.gdshader",
		"08 · Universal joint": "res://shaders/gallery/mechanical/08_universal_joint.gdshader",
		"09 · Telescoping tube with collar": "res://shaders/gallery/mechanical/09_telescoping_tube_with_collar.gdshader",
		"10 · Cam and follower": "res://shaders/gallery/mechanical/10_cam_and_follower.gdshader",
		"11 · Interleaved hinge knuckles": "res://shaders/gallery/mechanical/11_interleaved_hinge_knuckles.gdshader",
	},
	"Construction": {
		"01 · Dovetail joint": "res://shaders/gallery/construction/01_dovetail_joint.gdshader",
		"02 · Mortise and tenon": "res://shaders/gallery/construction/02_mortise_and_tenon.gdshader",
		"03 · Scarf joint": "res://shaders/gallery/construction/03_scarf_joint.gdshader",
		"04 · Tongue-and-groove boards": "res://shaders/gallery/construction/04_tongue_and_groove_boards.gdshader",
		"05 · Exposed plywood plies": "res://shaders/gallery/construction/05_exposed_plywood_plies.gdshader",
		"06 · Lapped corrugated sheet": "res://shaders/gallery/construction/06_lapped_corrugated_sheet.gdshader",
		"07 · Standing-seam metal fold": "res://shaders/gallery/construction/07_standing_seam_metal_fold.gdshader",
		"08 · Brick bond with recessed mortar, including Flemish bond": "res://shaders/gallery/construction/08_flemish_brick_bond.gdshader",
		"09 · Wedge-shaped arch stones": "res://shaders/gallery/construction/09_wedge_shaped_arch_stones.gdshader",
		"10 · Overlapping slate shingles": "res://shaders/gallery/construction/10_overlapping_slate_shingles.gdshader",
		"11 · Lead strips joining stained glass": "res://shaders/gallery/construction/11_lead_strips_joining_stained_glass.gdshader",
		"12 · Dry-stone wall": "res://shaders/gallery/construction/12_dry_stone_wall.gdshader",
		"13 · Clay roof tiles": "res://shaders/gallery/construction/13_clay_roof_tiles.gdshader",
		"14 · Cobblestones": "res://shaders/gallery/construction/14_cobblestones.gdshader",
		"15 · Glass curtain wall": "res://shaders/gallery/construction/15_glass_curtain_wall.gdshader",
	},
	"Textiles": {
		"01 · Stockinette knit loops": "res://shaders/gallery/textiles/01_stockinette_knit_loops.gdshader",
		"02 · Cable-knit crossings": "res://shaders/gallery/textiles/02_cable_knit_crossings.gdshader",
		"03 · Crochet chain": "res://shaders/gallery/textiles/03_crochet_chain.gdshader",
		"04 · Bobbin-lace junctions": "res://shaders/gallery/textiles/04_bobbin_lace_junctions.gdshader",
		"05 · Terry-cloth loop pile": "res://shaders/gallery/textiles/05_terry_cloth_loop_pile.gdshader",
		"06 · Satin-stitch embroidery following a contour": "res://shaders/gallery/textiles/06_satin_stitch_embroidery_following_a_contour.gdshader",
		"07 · Zipper teeth and slider": "res://shaders/gallery/textiles/07_zipper_teeth_and_slider.gdshader",
		"08 · Two-thread lockstitch seam": "res://shaders/gallery/textiles/08_two_thread_lockstitch_seam.gdshader",
		"09 · Quilted batting between stitches": "res://shaders/gallery/textiles/09_quilted_batting_between_stitches.gdshader",
		"10 · Woven selvedge": "res://shaders/gallery/textiles/10_woven_selvedge.gdshader",
		"11 · Unraveling knit with a dropped stitch": "res://shaders/gallery/textiles/11_unraveling_knit_with_a_dropped_stitch.gdshader",
		"12 · Velvet": "res://shaders/gallery/textiles/12_velvet.gdshader",
		"13 · Corduroy": "res://shaders/gallery/textiles/13_corduroy.gdshader",
		"14 · Chainmail": "res://shaders/gallery/textiles/14_chainmail.gdshader",
		"15 · Sequins": "res://shaders/gallery/textiles/15_sequins.gdshader",
	},
	"Wear": {
		"01 · Directional scuff scratches": "res://shaders/gallery/wear/01_directional_scuff_scratches.gdshader",
		"02 · Contact wear on handled high spots": "res://shaders/gallery/wear/02_contact_wear_on_handled_high_spots.gdshader",
		"03 · Fretting marks around a joint": "res://shaders/gallery/wear/03_fretting_marks_around_a_joint.gdshader",
		"04 · Pitting corrosion": "res://shaders/gallery/wear/04_pitting_corrosion.gdshader",
		"05 · Copper verdigris runoff": "res://shaders/gallery/wear/05_copper_verdigris_runoff.gdshader",
		"06 · Salt efflorescence on masonry": "res://shaders/gallery/wear/06_salt_efflorescence_on_masonry.gdshader",
		"07 · Hard-water rings": "res://shaders/gallery/wear/07_hard_water_rings.gdshader",
		"08 · Greasy fingerprint ridges": "res://shaders/gallery/wear/08_greasy_fingerprint_ridges.gdshader",
		"09 · Rain-cleaned tracks through dust": "res://shaders/gallery/wear/09_rain_cleaned_tracks_through_dust.gdshader",
		"10 · Soot spreading above a vent": "res://shaders/gallery/wear/10_soot_spreading_above_a_vent.gdshader",
		"11 · Lint trapped along a seam": "res://shaders/gallery/wear/11_lint_trapped_along_a_seam.gdshader",
		"12 · Rust spread": "res://shaders/gallery/wear/12_rust_spread.gdshader",
		"13 · Lichen growth": "res://shaders/gallery/wear/13_lichen_growth.gdshader",
		"14 · Melting": "res://shaders/gallery/wear/14_melting.gdshader",
		"15 · Charring front": "res://shaders/gallery/wear/15_charring_front.gdshader",
		"16 · Water staining": "res://shaders/gallery/wear/16_water_staining.gdshader",
	},
	"Liquids": {
		"01 · Impact splash crown": "res://shaders/gallery/liquids/01_impact_splash_crown.gdshader",
		"02 · Expanding capillary-wave packet": "res://shaders/gallery/liquids/02_expanding_capillary_wave_packet.gdshader",
		"03 · Coalescing droplet neck": "res://shaders/gallery/liquids/03_coalescing_droplet_neck.gdshader",
		"04 · Rivulet splitting around an obstacle": "res://shaders/gallery/liquids/04_rivulet_splitting_around_an_obstacle.gdshader",
		"05 · Pinned drop slipping down a surface": "res://shaders/gallery/liquids/05_pinned_drop_slipping_down_a_surface.gdshader",
		"06 · Capillary bridge between solids": "res://shaders/gallery/liquids/06_capillary_bridge_between_solids.gdshader",
		"07 · Kelvin ship wake behind a moving point": "res://shaders/gallery/liquids/07_kelvin_ship_wake_behind_a_moving_point.gdshader",
		"08 · Shoreline swash and retreat": "res://shaders/gallery/liquids/08_shoreline_swash_and_retreat.gdshader",
		"09 · Circular hydraulic jump": "res://shaders/gallery/liquids/09_circular_hydraulic_jump.gdshader",
		"10 · Liquid sheet breaking into ligaments": "res://shaders/gallery/liquids/10_liquid_sheet_breaking_into_ligaments.gdshader",
		"11 · Draining vortex funnel": "res://shaders/gallery/liquids/11_draining_vortex_funnel.gdshader",
		"12 · Deep-water swell": "res://shaders/gallery/liquids/12_deep_water_swell.gdshader",
		"13 · Shore break": "res://shaders/gallery/liquids/13_shore_break.gdshader",
		"14 · Rain rings on a pond": "res://shaders/gallery/liquids/14_rain_rings_on_a_pond.gdshader",
		"15 · River riffle over cobbles": "res://shaders/gallery/liquids/15_river_riffle_over_cobbles.gdshader",
	},
	"Snow and ice": {
		"01 · Ribbed icicle growth": "res://shaders/gallery/ice/01_ribbed_icicle_growth.gdshader",
		"02 · Windward rime accretion": "res://shaders/gallery/ice/02_windward_rime_accretion.gdshader",
		"03 · Clear glaze around a wire": "res://shaders/gallery/ice/03_clear_glaze_around_a_wire.gdshader",
		"04 · Needle ice lifting soil": "res://shaders/gallery/ice/04_needle_ice_lifting_soil.gdshader",
		"05 · Buried ice lenses": "res://shaders/gallery/ice/05_buried_ice_lenses.gdshader",
		"06 · Pancake ice with raised rims": "res://shaders/gallery/ice/06_pancake_ice_with_raised_rims.gdshader",
		"07 · Snowmelt sun cups": "res://shaders/gallery/ice/07_snowmelt_sun_cups.gdshader",
		"08 · Penitente spikes": "res://shaders/gallery/ice/08_penitente_spikes.gdshader",
		"09 · Refrozen granular crust": "res://shaders/gallery/ice/09_refrozen_granular_crust.gdshader",
		"10 · Compressed footprint with displaced snow": "res://shaders/gallery/ice/10_compressed_footprint_with_displaced_snow.gdshader",
		"11 · Meltwater channels incised into ice": "res://shaders/gallery/ice/11_meltwater_channels_incised_into_ice.gdshader",
	},
	"Plants": {
		"01 · Bark lenticels": "res://shaders/gallery/plants/01_bark_lenticels.gdshader",
		"02 · Overlapping bud scales": "res://shaders/gallery/plants/02_overlapping_bud_scales.gdshader",
		"03 · Pine cone opening with scale angle": "res://shaders/gallery/plants/03_pine_cone_opening_with_scale_angle.gdshader",
		"04 · Tendril coiling around a support": "res://shaders/gallery/plants/04_tendril_coiling_around_a_support.gdshader",
		"05 · Buttress-root flare": "res://shaders/gallery/plants/05_buttress_root_flare.gdshader",
		"06 · Hanging aerial roots": "res://shaders/gallery/plants/06_hanging_aerial_roots.gdshader",
		"07 · Recurved stem prickles": "res://shaders/gallery/plants/07_recurved_stem_prickles.gdshader",
		"08 · Winged samara seed": "res://shaders/gallery/plants/08_winged_samara_seed.gdshader",
		"09 · Packed pomegranate arils": "res://shaders/gallery/plants/09_packed_pomegranate_arils.gdshader",
		"10 · Seed pod splitting along a seam": "res://shaders/gallery/plants/10_seed_pod_splitting_along_a_seam.gdshader",
		"11 · Sunflower seed-head packing": "res://shaders/gallery/plants/11_sunflower_seed_head_packing.gdshader",
		"12 · Birch bark": "res://shaders/gallery/plants/12_birch_bark.gdshader",
		"13 · Pine bark plates": "res://shaders/gallery/plants/13_pine_bark_plates.gdshader",
		"14 · Rose petals": "res://shaders/gallery/plants/14_rose_petals.gdshader",
		"15 · Strawberry": "res://shaders/gallery/plants/15_strawberry.gdshader",
	},
	"Animal surfaces": {
		"01 · Human iris fibres responding to pupil dilation": "res://shaders/gallery/animal/01_human_iris_fibres_responding_to_pupil_dilation.gdshader",
		"02 · Compound-eye facets": "res://shaders/gallery/animal/02_compound_eye_facets.gdshader",
		"03 · Gecko toe-pad lamellae": "res://shaders/gallery/animal/03_gecko_toe_pad_lamellae.gdshader",
		"04 · Ridged butterfly wing scales": "res://shaders/gallery/animal/04_ridged_butterfly_wing_scales.gdshader",
		"05 · Radial limpet-shell ribs": "res://shaders/gallery/animal/05_radial_limpet_shell_ribs.gdshader",
		"06 · Chambered nautilus spiral": "res://shaders/gallery/animal/06_chambered_nautilus_spiral.gdshader",
		"07 · Hinged bivalve shell with growth lines": "res://shaders/gallery/animal/07_hinged_bivalve_shell_with_growth_lines.gdshader",
		"08 · Sea-urchin spine sockets": "res://shaders/gallery/animal/08_sea_urchin_spine_sockets.gdshader",
		"09 · Beetle wing cases opening along a seam": "res://shaders/gallery/animal/09_beetle_wing_cases_opening_along_a_seam.gdshader",
		"10 · Suction cup with a deformable sealing rim": "res://shaders/gallery/animal/10_suction_cup_with_a_deformable_sealing_rim.gdshader",
		"11 · Jointed insect antenna": "res://shaders/gallery/animal/11_jointed_insect_antenna.gdshader",
		"12 · Snake scales": "res://shaders/gallery/animal/12_snake_scales.gdshader",
		"13 · Fish scales": "res://shaders/gallery/animal/13_fish_scales.gdshader",
	},
	"Minerals": {
		"01 · Agate slice with bands growing inward from a cavity": "res://shaders/gallery/minerals/01_agate_slice_with_bands_growing_inward_from_a_cavity.gdshader",
		"02 · Quartz points lining a geode": "res://shaders/gallery/minerals/02_quartz_points_lining_a_geode.gdshader",
		"03 · Splitting mica sheets": "res://shaders/gallery/minerals/03_splitting_mica_sheets.gdshader",
		"04 · Intergrown pyrite cubes": "res://shaders/gallery/minerals/04_intergrown_pyrite_cubes.gdshader",
		"05 · Porous travertine": "res://shaders/gallery/minerals/05_porous_travertine.gdshader",
		"06 · Interlocking granite grains": "res://shaders/gallery/minerals/06_interlocking_granite_grains.gdshader",
		"07 · Garnet crystals embedded in schist": "res://shaders/gallery/minerals/07_garnet_crystals_embedded_in_schist.gdshader",
		"08 · Fossil fragments in a limestone cut": "res://shaders/gallery/minerals/08_fossil_fragments_in_a_limestone_cut.gdshader",
		"09 · Crossed metal bands in an etched meteorite": "res://shaders/gallery/minerals/09_crossed_metal_bands_in_an_etched_meteorite.gdshader",
		"10 · Branching manganese stains": "res://shaders/gallery/minerals/10_branching_manganese_stains.gdshader",
		"11 · Oriented inclusions producing a star sapphire": "res://shaders/gallery/minerals/11_oriented_inclusions_producing_a_star_sapphire.gdshader",
		"12 · Quartz cluster": "res://shaders/gallery/minerals/12_quartz_cluster.gdshader",
		"13 · Bismuth hopper crystal": "res://shaders/gallery/minerals/13_bismuth_hopper_crystal.gdshader",
		"14 · Labradorite": "res://shaders/gallery/minerals/14_labradorite.gdshader",
	},
	"Paper and print": {
		"01 · Folded paper crease with sheet thickness": "res://shaders/gallery/print/01_folded_paper_crease_with_sheet_thickness.gdshader",
		"02 · Corrugated cardboard cutaway": "res://shaders/gallery/print/02_corrugated_cardboard_cutaway.gdshader",
		"03 · Translucent watermark": "res://shaders/gallery/print/03_translucent_watermark.gdshader",
		"04 · Letterpress impression with ink squeeze": "res://shaders/gallery/print/04_letterpress_impression_with_ink_squeeze.gdshader",
		"05 · Offset halftone rosette": "res://shaders/gallery/print/05_offset_halftone_rosette.gdshader",
		"06 · Misregistered colour separations": "res://shaders/gallery/print/06_misregistered_colour_separations.gdshader",
		"07 · Watercolor pigment gathering at a drying edge": "res://shaders/gallery/print/07_watercolor_pigment_gathering_at_a_drying_edge.gdshader",
		"08 · Watercolor backrun bloom": "res://shaders/gallery/print/08_watercolor_backrun_bloom.gdshader",
		"09 · Graphite catching on paper tooth": "res://shaders/gallery/print/09_graphite_catching_on_paper_tooth.gdshader",
		"10 · Dry-brush bristle skips": "res://shaders/gallery/print/10_dry_brush_bristle_skips.gdshader",
		"11 · Combed marbling bands": "res://shaders/gallery/print/11_combed_marbling_bands.gdshader",
	},
	"Optics": {
		"01 · Fresnel lens grooves": "res://shaders/gallery/optics/01_fresnel_lens_grooves.gdshader",
		"02 · Lenticular view-selector sheet": "res://shaders/gallery/optics/02_lenticular_view_selector_sheet.gdshader",
		"03 · Ruled diffraction grating": "res://shaders/gallery/optics/03_ruled_diffraction_grating.gdshader",
		"04 · Corner-cube retroreflector": "res://shaders/gallery/optics/04_corner_cube_retroreflector.gdshader",
		"05 · Frosted transmissive diffuser": "res://shaders/gallery/optics/05_frosted_transmissive_diffuser.gdshader",
		"06 · Stress fringes between crossed polarizers": "res://shaders/gallery/optics/06_stress_fringes_between_crossed_polarizers.gdshader",
		"07 · Calcite double imaging": "res://shaders/gallery/optics/07_calcite_double_imaging.gdshader",
		"08 · Graded-index rod lens": "res://shaders/gallery/optics/08_graded_index_rod_lens.gdshader",
		"09 · Privacy microlouver film": "res://shaders/gallery/optics/09_privacy_microlouver_film.gdshader",
		"10 · Cylindrical anamorphic lens": "res://shaders/gallery/optics/10_cylindrical_anamorphic_lens.gdshader",
		"11 · Overlapping blades of a variable iris": "res://shaders/gallery/optics/11_overlapping_blades_of_a_variable_iris.gdshader",
	},
	"Local deformation": {
		"01 · Hose kink with a collapsing bore": "res://shaders/gallery/deformation/01_hose_kink_with_a_collapsing_bore.gdshader",
		"02 · Folding bellows": "res://shaders/gallery/deformation/02_folding_bellows.gdshader",
		"03 · Soft contact flattening": "res://shaders/gallery/deformation/03_soft_contact_flattening.gdshader",
	},
}
const TOOL_VIEWS := ["Gallery", "Grazing", "Cutaway", "Close-up"]
const TERRAIN_VIEWS := ["Gallery", "Close-up", "Reverse"]
const COMPONENT_IDS := {"Combined": 0, "Transmission": 1, "Scattering": 2, "Emission": 3, "Second scattering": 4}
const RESOLUTIONS := {"High · Full resolution": 1.0, "Mid · Half resolution": 0.5, "Low · Quarter resolution": 0.25}
const SETTINGS_PATH := "user://viewer.cfg"
enum Menu { STUDIES, VIEWS, RESOLUTION }

@onready var viewer: VBoxContainer = $Viewer
@onready var controls: BoxContainer = $Viewer/Panel/Controls
@onready var preview: TextureRect = %Preview
@onready var render_target: SubViewport = %Viewport
@onready var surface: ColorRect = %Surface
@onready var study: Button = %Study
@onready var wind: CheckButton = %Wind
@onready var view: Button = %View
@onready var reset: Button = %Reset
@onready var quality: Button = %Quality
@onready var fps_toggle: Button = %FpsToggle
@onready var fps_label: Label = %FpsLabel
@onready var fps_timer: Timer = %FpsTimer
@onready var volume_lighting = %VolumeLighting
@onready var terrain_detail = %TerrainDetail
@onready var picker = $Picker

var settings := ConfigFile.new()
var study_material := ShaderMaterial.new()
var study_paths := {}
var selected_study: String
var view_index := 0
var view_names := TOOL_VIEWS
var selected_resolution := "High · Full resolution"
const GALLERY_OPTIONS := {
	"uOpen": ["Default", "Alternate"],
	"uDilation": ["Resting pupil", "Dilated pupil"],
	"uPressure": ["Resting", "Under pressure"],
	"uLightMode": ["Studio", "Neutral", "Grazing", "Backlit"],
	"uLightPreset": ["Studio", "Front light", "Grazing", "Backlit"],
}
var gallery_option := ""
const FIBRE_BACKLIGHT := [1.45, 1.10, 1.50, 1.35, 1.80, 1.00, 0.90, 1.15, 1.00, 1.60]
var fibre_backlight := 0.0
var fibre_internal := 0.0
var component_view := false
var plane_view := false
var timed_animation := false
var has_wind := false
var animation_time := 0.0
var orbit := Vector2.ZERO
var active_finger := -1
var mouse_dragging := false
var frame_pending := false
var resume_detail := false
var resume_redraw := false
var menu := Menu.STUDIES

func _ready() -> void:
	RenderingServer.frame_post_draw.connect(_frame_drawn)
	for collection in COLLECTIONS.values():
		study_paths.merge(collection)
	preview.texture = render_target.get_texture()
	surface.material = study_material
	%PreviousStudy.pressed.connect(_step_study.bind(-1))
	study.pressed.connect(_open_picker.bind(Menu.STUDIES))
	%NextStudy.pressed.connect(_step_study.bind(1))
	view.pressed.connect(_open_picker.bind(Menu.VIEWS))
	quality.pressed.connect(_open_picker.bind(Menu.RESOLUTION))
	picker.chosen.connect(_choose)
	picker.dismissed.connect(_close_picker)
	reset.pressed.connect(_set_orbit.bind(Vector2.ZERO))
	wind.toggled.connect(_set_wind)
	preview.gui_input.connect(_on_preview_input)
	preview.resized.connect(_resize_preview)
	get_window().size_changed.connect(_resize_preview.call_deferred)
	fps_timer.timeout.connect(_update_fps)
	if settings.load(SETTINGS_PATH) == OK:
		var saved = settings.get_value("display", "resolution", selected_resolution)
		if saved in RESOLUTIONS:
			selected_resolution = saved
	fps_toggle.button_pressed = settings.get_value("display", "show_fps", false) == true
	_set_fps_visible(fps_toggle.button_pressed)
	fps_toggle.toggled.connect(_toggle_fps)
	quality.text = selected_resolution.get_slice(" · ", 0) + " res  ▾"
	_select_study(study_paths.keys()[0])

func _toggle_fps(enabled: bool) -> void:
	settings.set_value("display", "show_fps", enabled)
	settings.save(SETTINGS_PATH)
	_set_fps_visible(enabled)

func _set_fps_visible(enabled: bool) -> void:
	fps_label.visible = enabled
	if enabled:
		_update_fps()
		fps_timer.start()
	else:
		fps_timer.stop()

func _update_fps() -> void:
	fps_label.text = "%d FPS" % Engine.get_frames_per_second()

func _open_picker(which: Menu) -> void:
	resume_detail = terrain_detail.is_processing()
	resume_redraw = frame_pending
	if resume_detail:
		terrain_detail.cancel()
	active_finger = -1
	mouse_dragging = false
	menu = which
	viewer.hide()
	OS.low_processor_usage_mode = true
	render_target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if menu == Menu.VIEWS:
		picker.open("Study setting" if gallery_option else ("Light component" if component_view else "Camera view"), {"": view_names}, view_names[view_index], false)
	elif menu == Menu.RESOLUTION:
		picker.open("Render resolution", {"": RESOLUTIONS.keys()}, selected_resolution, false)
	else:
		var groups := {}
		for group in COLLECTIONS:
			groups[group] = COLLECTIONS[group].keys()
		picker.open("Choose a study", groups, selected_study, true)

func _close_picker() -> void:
	picker.hide()
	viewer.show()
	OS.low_processor_usage_mode = not (wind.visible and wind.button_pressed)
	if wind.visible and wind.button_pressed:
		render_target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	elif resume_redraw or resume_detail:
		_redraw()
	if menu == Menu.VIEWS:
		view.grab_focus()
	elif menu == Menu.RESOLUTION:
		quality.grab_focus()
	else:
		study.grab_focus()
	_resize_preview()

func _choose(label: String) -> void:
	_close_picker()
	if menu == Menu.VIEWS:
		_set_view(view_names.find(label))
	elif menu == Menu.RESOLUTION:
		selected_resolution = label
		quality.text = label.get_slice(" · ", 0) + " res  ▾"
		settings.set_value("display", "resolution", label)
		settings.save(SETTINGS_PATH)
		_resize_preview()
	else:
		_select_study(label)

func _set_view(index: int) -> void:
	view_index = index
	if not gallery_option.is_empty():
		view.text = "%s  ▾" % view_names[index]
		view.tooltip_text = "Study setting"
		if gallery_option in ["uLightMode", "uLightPreset"]:
			study_material.set_shader_parameter(gallery_option, index)
			if fibre_internal > 0.0:
				study_material.set_shader_parameter("uInternalLight", [fibre_internal, 0.0, 0.0, fibre_backlight][index])
		else:
			study_material.set_shader_parameter(gallery_option, float(index))
		_redraw()
	elif component_view:
		view.text = "Layers  ▾"
		view.tooltip_text = view_names[index]
		study_material.set_shader_parameter("uComponent", COMPONENT_IDS[view_names[index]])
		_redraw()
	else:
		view.text = "%s  ▾" % view_names[index]
		view.tooltip_text = "Camera view"
		study_material.set_shader_parameter("uView", index)
		_set_orbit(Vector2.ZERO)

func _step_study(direction: int) -> void:
	var labels := study_paths.keys()
	var index := wrapi(labels.find(selected_study) + direction, 0, labels.size())
	_select_study(labels[index])

func _select_study(label: String) -> void:
	var path: String = study_paths[label]
	selected_study = label
	study.text = "%s  ▾" % label
	study_material.shader = load(path)
	study_material.set_shader_parameter("uResolution", Vector2(render_target.size))
	var is_terrain := path.begins_with("res://shaders/terrain/")
	terrain_detail.select(path.get_base_dir().path_join("original").path_join(path.get_file()) if is_terrain else "", study_material)
	if is_terrain:
		var field_path := path.get_base_dir().path_join("maps").path_join(path.get_file().get_basename() + ".res")
		var elevations: Image = load(field_path)
		var bounds: Image = load(field_path.get_basename() + "_bounds.res")
		study_material.set_shader_parameter("height_field", ImageTexture.create_from_image(elevations))
		study_material.set_shader_parameter("height_bounds", ImageTexture.create_from_image(bounds))
	else:
		study_material.set_shader_parameter("height_field", null)
		study_material.set_shader_parameter("height_bounds", null)
	var is_volume := path.begins_with("res://shaders/volumes/")
	var volume_number := path.get_file().left(2).to_int() if is_volume else 0
	plane_view = volume_number > 20
	var uniform_names := []
	for uniform_info in study_material.shader.get_shader_uniform_list():
		uniform_names.append(String(uniform_info.name))
	if "plant_roots" in uniform_names:
		var root_path := path.get_base_dir().path_join("maps").path_join(path.get_file().get_basename() + "_roots.res")
		study_material.set_shader_parameter("plant_roots", ImageTexture.create_from_image(load(root_path)))
	else:
		study_material.set_shader_parameter("plant_roots", null)
	if "phaseTable" in uniform_names:
		var table: Image = load("res://shaders/volumes/phase_table.res")
		study_material.set_shader_parameter("phaseTable", ImageTexture.create_from_image(table))
	else:
		study_material.set_shader_parameter("phaseTable", null)
	# In Underwater shimmer (09) only the source intensity animates. Its
	# optical depth and light direction stay fixed for the entire playback.
	volume_lighting.configure(study_material, "lightField" in uniform_names, "bounceField" in uniform_names, volume_number != 9)
	var is_gallery := path.begins_with("res://shaders/gallery/")
	if "uReceiver" in uniform_names:
		var receiver_path := path.get_base_dir().path_join("receivers").path_join(path.get_file().get_basename() + ".res")
		study_material.set_shader_parameter("uReceiver", ImageTexture.create_from_image(load(receiver_path)))
		study_material.set_shader_parameter("uHasReceiver", true)
		if "uTime" in uniform_names:
			study_material.set_shader_parameter("uTime", 0.0)
	else:
		study_material.set_shader_parameter("uReceiver", null)
	gallery_option = ""
	fibre_internal = 0.0
	if is_gallery:
		for option in GALLERY_OPTIONS:
			if option in uniform_names:
				gallery_option = option
				break
		if path.get_base_dir().ends_with("/fibres") and "uInternalLight" in uniform_names:
			fibre_backlight = FIBRE_BACKLIGHT[int(path.get_file().left(2)) - 1]
			fibre_internal = RenderingServer.shader_get_parameter_default(study_material.shader.get_rid(), "uInternalLight")
	component_view = "uComponent" in uniform_names
	var next_views := TERRAIN_VIEWS if is_terrain else TOOL_VIEWS
	if not gallery_option.is_empty():
		next_views = GALLERY_OPTIONS[gallery_option]
	elif component_view:
		next_views = volume_components(volume_number)
	if not gallery_option.is_empty() or component_view or next_views != view_names:
		view_index = 0
	view_names = next_views
	view.visible = not gallery_option.is_empty() or component_view or "uView" in uniform_names
	if view.visible:
		_set_view(view_index)
	timed_animation = (is_terrain or is_volume or is_gallery) and "uTime" in uniform_names and not "uReceiver" in uniform_names
	has_wind = "uWindStrength" in uniform_names
	wind.visible = has_wind or timed_animation
	wind.text = "Wind" if has_wind else ("Play" if is_volume or is_gallery else "Water")
	wind.set_pressed_no_signal(false)
	animation_time = 1.4 if is_volume else 0.0
	_set_orbit(Vector2.ZERO)
	_resize_preview()
	_set_wind(wind.visible and wind.button_pressed)

func volume_components(number: int) -> Array:
	var names := ["Combined"]
	if number <= 20:
		names.append("Transmission")
	if (number > 10 and number <= 20 and number not in [13, 19]) or number == 38:
		names.append("Scattering")
	if number in [13, 14, 19, 38]:
		names.append("Emission")
	if number == 20:
		names.append("Second scattering")
	return names

func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and active_finger == -1:
			active_finger = event.index
		elif not event.pressed and active_finger == event.index:
			active_finger = -1
	elif event is InputEventScreenDrag:
		if event.index == active_finger:
			_drag(event.relative)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			mouse_dragging = event.pressed
	elif event is InputEventMouseMotion and mouse_dragging and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag(event.relative)
		else:
			mouse_dragging = false

func _drag(delta: Vector2) -> void:
	var sensitivity := PI / maxf(1.0, minf(preview.size.x, preview.size.y))
	_set_orbit(orbit + Vector2(-delta.x, delta.y) * sensitivity)

func _set_orbit(value: Vector2) -> void:
	if plane_view:
		orbit = value.clamp(Vector2(-1.5, -1.25), Vector2(1.5, 1.25))
	else:
		orbit = Vector2(wrapf(value.x, -PI, PI), clampf(value.y, -1.25, 1.25))
	volume_lighting.update_camera(orbit)
	study_material.set_shader_parameter("uOrbit", orbit)
	reset.disabled = orbit.is_zero_approx()
	_redraw()

func _resize_preview() -> void:
	controls.vertical = size.x < 624.0
	if not viewer.visible or preview.size.x < 1.0 or preview.size.y < 1.0:
		return
	# The root fills the window in logical canvas units. Its client size is
	# the drawable pixel size, including the stretch applied on high-DPI phones.
	var scale_to_screen := Vector2(get_window().size) / size.max(Vector2.ONE)
	var pixels := preview.size * scale_to_screen * float(RESOLUTIONS[selected_resolution])
	var target_size := Vector2i(pixels.round()).max(Vector2i(2, 2))
	if target_size != render_target.size:
		render_target.size = target_size
		study_material.set_shader_parameter("uResolution", Vector2(target_size))
		_redraw()

func _frame_drawn() -> void:
	if viewer.visible:
		frame_pending = false

func _redraw() -> void:
	if viewer.visible and not (wind.visible and wind.button_pressed):
		terrain_detail.restart()
	if render_target.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		frame_pending = true
		render_target.render_target_update_mode = SubViewport.UPDATE_ONCE

func _set_wind(enabled: bool) -> void:
	frame_pending = not enabled
	OS.low_processor_usage_mode = not enabled
	if has_wind:
		study_material.set_shader_parameter("uWindStrength", 0.7 if enabled else 0.0)
	if timed_animation:
		study_material.set_shader_parameter("uTime", animation_time)
		volume_lighting.update_time(animation_time)
	set_process(enabled and timed_animation)
	render_target.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_ONCE
	if enabled:
		terrain_detail.cancel()
	elif viewer.visible:
		terrain_detail.restart()

func _process(delta: float) -> void:
	if picker.visible:
		return
	animation_time += delta
	volume_lighting.update_time(animation_time)
	study_material.set_shader_parameter("uTime", animation_time)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		active_finger = -1
		mouse_dragging = false
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(picker) and picker.visible:
			_close_picker()
		else:
			get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if picker.visible and event.is_action_pressed("ui_cancel"):
		_close_picker()
		get_viewport().set_input_as_handled()
