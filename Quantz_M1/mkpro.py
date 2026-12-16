import json
pro = {
 "board": {"design_settings": {
   "defaults": {"board_outline_line_width": 0.1, "copper_line_width": 0.2, "copper_text_size_h": 1.5, "copper_text_size_v": 1.5,
                "copper_text_thickness": 0.3, "other_line_width": 0.1, "silk_line_width": 0.15, "silk_text_size_h": 0.8,
                "silk_text_size_v": 0.8, "silk_text_thickness": 0.13},
   "rules": {"min_clearance": 0.15, "min_copper_edge_clearance": 0.3, "min_hole_clearance": 0.2, "min_hole_to_hole": 0.25,
             "min_through_hole_diameter": 0.2, "min_track_width": 0.15, "min_via_annular_width": 0.1, "min_via_diameter": 0.5,
             "min_silk_clearance": 0.10, "min_text_height": 0.5, "min_text_thickness": 0.08, "min_microvia_diameter": 0.2,
             "min_microvia_drill": 0.1, "solder_mask_clearance": 0.05, "solder_mask_min_width": 0.1}}},
 "meta": {"filename": "quantz_m1.kicad_pro", "version": 1},
 "net_settings": {
   "classes": [
     {"name": "Default", "clearance": 0.15, "track_width": 0.16, "via_diameter": 0.5, "via_drill": 0.3,
      "diff_pair_gap": 0.2, "diff_pair_via_gap": 0.25, "diff_pair_width": 0.2, "microvia_diameter": 0.3, "microvia_drill": 0.1,
      "bus_width": 12, "line_style": 0, "wire_width": 6, "pcb_color": "rgba(0, 0, 0, 0.000)", "schematic_color": "rgba(0, 0, 0, 0.000)"},
     {"name": "Power", "clearance": 0.15, "track_width": 0.4, "via_diameter": 0.5, "via_drill": 0.3,
      "diff_pair_gap": 0.2, "diff_pair_via_gap": 0.25, "diff_pair_width": 0.2, "microvia_diameter": 0.3, "microvia_drill": 0.1,
      "bus_width": 12, "line_style": 0, "wire_width": 6, "pcb_color": "rgba(0, 0, 0, 0.000)", "schematic_color": "rgba(0, 0, 0, 0.000)"}],
   "meta": {"version": 3},
   "netclass_assignments": None,
   "netclass_patterns": [{"netclass": "Power", "pattern": p} for p in ["VBUS1","VBUS2","VSYS","VBAT","FUSED","SW_VBUS"]]},
 "sheets": [], "text_variables": {}}
json.dump(pro, open('quantz_m1.kicad_pro', 'w'), indent=2)
