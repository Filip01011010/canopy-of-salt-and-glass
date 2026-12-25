#!/usr/bin/env python3
"""
Canopy of Salt & Glass — Canonical Lore Source of Truth & Consistency Verifier (v2.0).

Validates referential integrity, location graph symmetry & 100% reachability,
public transit routes, crafting & quest DAG acyclicity, timeline chronology,
solarpunk non-violent invariants, Lore-Driven quest activation sequences,
NPC Status-Driven quest conditions & continuity fallbacks, Discovery triggers,
Surprise Events, World Mutation Rules, Continuity Contracts (zero soft-locks),
50+ hour playtime floor, and live sync against `world/world.json`.

Usage:
    python3 lore/verify_lore.py                # Run full consistency suite
    python3 lore/verify_lore.py --summary      # Print detailed database metrics
    python3 lore/verify_lore.py --lookup <id>  # Inspect an entity and all inbound refs
    python3 lore/verify_lore.py --json-report  # Emit machine-readable audit JSON
"""

from __future__ import annotations

import argparse
import json
import sys
from collections import defaultdict, deque
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
DB_DIR = REPO_ROOT / "lore" / "db"
WORLD_CARTRIDGE_PATH = REPO_ROOT / "world" / "world.json"

DB_FILES = {
    "theme": "theme_and_canon.json",
    "timeline": "timeline_and_backstory.json",
    "realm": "realm_and_locations.json",
    "factions": "factions.json",
    "items": "items_and_crafting.json",
    "vehicles": "vehicles.json",
    "enemies": "enemies_and_hazards.json",
    "npcs": "npcs.json",
    "quests": "quests_and_story.json",
    "reactive": "reactive_world_events.json",
    "gameplay": "gameplay_systems.json",
    "dialogues": "dialogues.json",
    "skills_equip": "player_skills_and_equipment.json",
}


class LoreConsistencyVerifier:
    def __init__(self) -> None:
        self.db: dict[str, Any] = {}
        self.world_json: dict[str, Any] = {}
        self.errors: list[str] = []
        self.warnings: list[str] = []
        self.checks_passed: int = 0
        self.entity_index: dict[str, tuple[str, dict[str, Any]]] = {}

    def error(self, msg: str) -> None:
        self.errors.append(msg)

    def warn(self, msg: str) -> None:
        self.warnings.append(msg)

    def passed(self) -> None:
        self.checks_passed += 1

    def load_all(self) -> bool:
        for key, filename in DB_FILES.items():
            path = DB_DIR / filename
            if not path.exists():
                self.error(f"Missing database file: {path}")
                return False
            try:
                with path.open("r", encoding="utf-8") as fh:
                    self.db[key] = json.load(fh)
                self.passed()
            except json.JSONDecodeError as exc:
                self.error(f"Invalid JSON in {filename}: {exc}")
                return False

        if not WORLD_CARTRIDGE_PATH.exists():
            self.error(f"Missing live cartridge: {WORLD_CARTRIDGE_PATH}")
            return False
        try:
            with WORLD_CARTRIDGE_PATH.open("r", encoding="utf-8") as fh:
                self.world_json = json.load(fh)
            self.passed()
        except json.JSONDecodeError as exc:
            self.error(f"Invalid JSON in world/world.json: {exc}")
            return False
        return True

    def _register_ids(self, collection: list[dict[str, Any]], kind: str) -> set[str]:
        seen: set[str] = set()
        for item in collection:
            eid = item.get("id")
            if not eid or not isinstance(eid, str):
                self.error(f"[{kind}] Entry missing string 'id': {item}")
                continue
            if eid in seen:
                self.error(f"[{kind}] Duplicate ID '{eid}'")
            seen.add(eid)
            if eid in self.entity_index and kind not in ("era", "lore_node"):
                prev_kind, _ = self.entity_index[eid]
                if not {prev_kind, kind} == {"era", "lore_node"}:
                    self.error(f"Global ID collision for '{eid}' between {prev_kind} and {kind}")
            self.entity_index[eid] = (kind, item)
        self.passed()
        return seen

    def run_all_checks(self) -> dict[str, Any]:
        if not self.load_all():
            return self._build_report()

        theme = self.db["theme"]
        timeline = self.db["timeline"]
        realm = self.db["realm"]
        factions_db = self.db["factions"]
        items_db = self.db["items"]
        vehicles_db = self.db["vehicles"]
        enemies_db = self.db["enemies"]
        npcs_db = self.db["npcs"]
        quests_db = self.db["quests"]
        reactive_db = self.db["reactive"]
        gameplay = self.db["gameplay"]

        current_year = theme["current_year_ce"]

        # 1. Index all entity registries and verify global ID uniqueness
        time_slots = {t["id"] for t in theme["calendar_system"]["time_slots"]}
        strata_ids = {s["id"] for s in realm["realm"]["vertical_strata"]}
        era_ids = self._register_ids(timeline["eras"], "era")
        event_ids = self._register_ids(timeline["historical_events"], "historical_event")
        lore_ids = self._register_ids(timeline["lore_nodes"], "lore_node")
        region_ids = self._register_ids(realm["regions"], "region")
        location_ids = self._register_ids(realm["locations"], "location")
        transit_ids = self._register_ids(realm.get("transit_routes", []), "transit_route")
        faction_ids = self._register_ids(factions_db["factions"], "faction")
        item_ids = self._register_ids(items_db["items"], "item")
        vehicle_ids = self._register_ids(vehicles_db["vehicles"], "vehicle")
        enemy_ids = self._register_ids(enemies_db["enemies"], "enemy")
        npc_ids = self._register_ids(npcs_db["npcs"], "npc")
        quest_ids = self._register_ids(quests_db["quests"], "quest")
        twist_ids = self._register_ids(quests_db["plot_twists"], "plot_twist")
        ending_ids = self._register_ids(quests_db["endings"], "ending")
        surprise_ids = self._register_ids(reactive_db["surprise_events"], "surprise_event")
        mutation_ids = self._register_ids(reactive_db["world_mutation_rules"], "world_mutation_rule")
        posture_ids = self._register_ids(reactive_db["npc_posture_tiers"], "npc_posture_tier")
        contract_ids = self._register_ids(reactive_db["continuity_contracts"], "continuity_contract")
        axis_ids = self._register_ids(gameplay["social_axes"], "social_axis")
        world_var_ids = self._register_ids(gameplay["world_vars"], "world_var")
        module_ids = self._register_ids(gameplay["modules"], "module")
        verb_ids = set(gameplay["action_verbs"])

        # 2. Timeline & Backstory checks
        eras_by_id = {e["id"]: e for e in timeline["eras"]}
        for era in timeline["eras"]:
            if era["start_year_ce"] > era["end_year_ce"]:
                self.error(f"Era '{era['id']}' has start_year_ce > end_year_ce")
            if era["end_year_ce"] > current_year:
                self.error(f"Era '{era['id']}' exceeds present year {current_year} CE")
        prev_year = -99999
        for evt in timeline["historical_events"]:
            yr = evt["year_ce"]
            if yr > current_year:
                self.error(f"Historical event '{evt['id']}' year {yr} > {current_year} CE")
            if yr < prev_year:
                self.error(f"Historical events out of chronological order at '{evt['id']}' ({yr} < {prev_year})")
            prev_year = yr
            era = eras_by_id.get(evt["era_id"])
            if not era:
                self.error(f"Event '{evt['id']}' references unknown era_id '{evt['era_id']}'")
            elif not (era["start_year_ce"] <= yr <= era["end_year_ce"]):
                self.error(
                    f"Event '{evt['id']}' year {yr} outside era '{era['id']}' "
                    f"[{era['start_year_ce']}..{era['end_year_ce']}]"
                )
        for edge in timeline["lore_edges"]:
            if edge["from"] not in lore_ids:
                self.error(f"Lore edge 'from' unknown lore_id '{edge['from']}'")
            if edge["to"] not in lore_ids:
                self.error(f"Lore edge 'to' unknown lore_id '{edge['to']}'")
        self.passed()

        # 3. Realm, Regions, Locations & Public Transit Routes
        locs_by_id = {loc["id"]: loc for loc in realm["locations"]}
        for reg in realm["regions"]:
            for fid in reg["dominant_factions"]:
                if fid not in faction_ids:
                    self.error(f"Region '{reg['id']}' references unknown faction '{fid}'")
        for loc in realm["locations"]:
            lid = loc["id"]
            if loc["region_id"] not in region_ids:
                self.error(f"Location '{lid}' references unknown region '{loc['region_id']}'")
            if loc["stratum"] not in strata_ids:
                self.error(f"Location '{lid}' references unknown stratum '{loc['stratum']}'")
            for clue in loc["lore_clues"]:
                if clue not in lore_ids:
                    self.error(f"Location '{lid}' references unknown lore_clue '{clue}'")
            for neighbor in loc["connected_to"]:
                if neighbor not in location_ids:
                    self.error(f"Location '{lid}' connects to unknown location '{neighbor}'")
                elif neighbor == lid:
                    self.error(f"Location '{lid}' has a self-loop in connected_to")
                elif lid not in locs_by_id[neighbor]["connected_to"]:
                    self.error(f"Asymmetric location connection: '{lid}' -> '{neighbor}' missing reverse edge")

        # BFS reachability from starting location
        start_loc = theme["protagonist_canon"]["starting_location"]
        if start_loc not in location_ids:
            self.error(f"Protagonist starting_location '{start_loc}' not found in locations")
        else:
            visited = {start_loc}
            queue = deque([start_loc])
            while queue:
                curr = queue.popleft()
                for nxt in locs_by_id[curr]["connected_to"]:
                    if nxt not in visited:
                        visited.add(nxt)
                        queue.append(nxt)
            unreachable = location_ids - visited
            if unreachable:
                self.error(f"Unreachable locations from '{start_loc}': {sorted(unreachable)}")

        # Transit routes verification
        for tr in realm.get("transit_routes", []):
            trid = tr["id"]
            if tr["vehicle_id"] not in vehicle_ids:
                self.error(f"Transit route '{trid}' references unknown vehicle '{tr['vehicle_id']}'")
            if tr["operator_faction_id"] not in faction_ids:
                self.error(f"Transit route '{trid}' references unknown faction '{tr['operator_faction_id']}'")
            if len(tr["stops"]) < 2:
                self.error(f"Transit route '{trid}' must have at least 2 stops")
            for stop in tr["stops"]:
                if stop not in location_ids:
                    self.error(f"Transit route '{trid}' references unknown stop '{stop}'")
            for ts in tr["active_time_slots"]:
                if ts not in time_slots:
                    self.error(f"Transit route '{trid}' references unknown time_slot '{ts}'")
        self.passed()

        # 4. Factions checks
        for fac in factions_db["factions"]:
            fid = fac["id"]
            if fac["founded_year_ce"] > current_year:
                self.error(f"Faction '{fid}' founded after {current_year} CE")
            if fac["headquarters_location_id"] not in location_ids:
                self.error(f"Faction '{fid}' HQ '{fac['headquarters_location_id']}' unknown")
            if fac["leader_npc_id"] not in npc_ids:
                self.error(f"Faction '{fid}' leader '{fac['leader_npc_id']}' unknown")
            for ax in fac["primary_social_axes"]:
                if ax not in axis_ids:
                    self.error(f"Faction '{fid}' primary_social_axis '{ax}' unknown")
            for other_fid in fac["diplomacy"]:
                if other_fid not in faction_ids:
                    self.error(f"Faction '{fid}' diplomacy references unknown faction '{other_fid}'")
        self.passed()

        # 5. Items & Crafting DAG check
        items_by_id = {it["id"]: it for it in items_db["items"]}
        for it in items_db["items"]:
            iid = it["id"]
            if it["required_module"] not in module_ids:
                self.error(f"Item '{iid}' unknown required_module '{it['required_module']}'")
            for ing in it["crafting_recipe"]:
                if ing not in item_ids:
                    self.error(f"Item '{iid}' recipe ingredient '{ing}' unknown")
                if ing == iid:
                    self.error(f"Item '{iid}' has self-referential recipe")
        self._check_dag(
            {iid: it["crafting_recipe"] for iid, it in items_by_id.items()},
            "Crafting Recipes",
        )

        # 6. Vehicles checks
        for veh in vehicles_db["vehicles"]:
            vid = veh["id"]
            if veh["faction_id"] not in faction_ids:
                self.error(f"Vehicle '{vid}' unknown faction '{veh['faction_id']}'")
            if veh["required_module"] not in module_ids:
                self.error(f"Vehicle '{vid}' unknown module '{veh['required_module']}'")
            if veh["iconic_owner_npc_id"] not in npc_ids:
                self.error(f"Vehicle '{vid}' unknown iconic owner '{veh['iconic_owner_npc_id']}'")
            for mat in veh["crafting_materials"]:
                if mat not in item_ids:
                    self.error(f"Vehicle '{vid}' unknown crafting material '{mat}'")
        self.passed()

        # 7. Enemies & Hazards checks + Solarpunk Non-Violent Invariant
        forbidden_tags: set[str] = set()
        for inv in theme["canon_invariants"]:
            forbidden_tags.update(inv.get("forbidden_tags", []))

        for enm in enemies_db["enemies"]:
            eid = enm["id"]
            if enm["related_faction_id"] not in faction_ids:
                self.error(f"Enemy '{eid}' unknown related_faction_id '{enm['related_faction_id']}'")
            for hloc in enm["habitat_locations"]:
                if hloc not in location_ids:
                    self.error(f"Enemy '{eid}' unknown habitat location '{hloc}'")
            for ts in enm["active_time_slots"]:
                if ts not in time_slots:
                    self.error(f"Enemy '{eid}' unknown time_slot '{ts}'")
            for ci in enm["countermeasure_items"]:
                if ci not in item_ids:
                    self.error(f"Enemy '{eid}' unknown countermeasure_item '{ci}'")
            for mod in enm["required_modules"]:
                if mod not in module_ids:
                    self.error(f"Enemy '{eid}' unknown required_module '{mod}'")
            for dr in enm["drops"]:
                if dr not in item_ids:
                    self.error(f"Enemy '{eid}' unknown drop item '{dr}'")
            if not enm.get("non_lethal_resolution") or "non_lethal" not in enm.get("tags", []):
                self.error(f"Enemy '{eid}' violates INV_NON_VIOLENT_SOLARPUNK")
            bad = forbidden_tags.intersection(set(enm.get("tags", [])))
            if bad:
                self.error(f"Enemy '{eid}' carries forbidden canon tag(s): {sorted(bad)}")
        self.passed()

        # 8. NPCs, Reactive Profiles & Social Relation Graph checks
        for npc in npcs_db["npcs"]:
            nid = npc["id"]
            if npc["faction_id"] not in faction_ids:
                self.error(f"NPC '{nid}' unknown faction_id '{npc['faction_id']}'")
            if npc["birth_or_activation_year_ce"] > current_year:
                self.error(f"NPC '{nid}' birth/activation year > {current_year} CE")
            if npc["location_id"] not in location_ids:
                self.error(f"NPC '{nid}' unknown location_id '{npc['location_id']}'")
            sched = npc.get("schedule", {})
            if set(sched.keys()) != time_slots:
                self.error(f"NPC '{nid}' schedule keys mismatch canonical time_slots")
            for ts, sloc in sched.items():
                if sloc not in location_ids:
                    self.error(f"NPC '{nid}' schedule '{ts}' references unknown location '{sloc}'")
            if set(npc["initial_stats"].keys()) != axis_ids:
                self.error(f"NPC '{nid}' initial_stats axes mismatch canonical social_axes")
            if npc["belief_lore_id"] not in lore_ids:
                self.error(f"NPC '{nid}' unknown belief_lore_id '{npc['belief_lore_id']}'")
            for fav in npc["favorite_items"]:
                if fav not in item_ids:
                    self.error(f"NPC '{nid}' unknown favorite_item '{fav}'")
            pq = npc.get("personal_quest_id")
            if pq is not None and pq not in quest_ids:
                self.error(f"NPC '{nid}' unknown personal_quest_id '{pq}'")
            rp = npc.get("reactive_profile")
            if not isinstance(rp, dict) or not rp.get("warm_ally_behavior") or not rp.get("alienated_behavior"):
                self.error(f"NPC '{nid}' missing required reactive_profile behavior specification")

        for rel in npcs_db["relations"]:
            if rel["from_npc"] not in npc_ids:
                self.error(f"Relation from_npc '{rel['from_npc']}' unknown")
            if rel["to_npc"] not in npc_ids:
                self.error(f"Relation to_npc '{rel['to_npc']}' unknown")
            if rel["from_npc"] == rel["to_npc"]:
                self.error(f"Self-loop social relation on '{rel['from_npc']}'")
        self.passed()

        # 9. Quests: General + Lore-Driven + NPC-Status + Discovery + Playtime + DAG
        for act in quests_db["acts"]:
            for r in act["regions"]:
                if r not in region_ids:
                    self.error(f"Act {act['act']} references unknown region '{r}'")

        quests_by_id = {q["id"]: q for q in quests_db["quests"]}
        total_minutes = 0
        minutes_by_category: dict[str, int] = defaultdict(int)
        count_by_category: dict[str, int] = defaultdict(int)
        minutes_by_act: dict[int, int] = defaultdict(int)

        for q in quests_db["quests"]:
            qid = q["id"]
            cat = q["category"]
            mins = q["estimated_minutes"]
            if mins <= 0:
                self.error(f"Quest '{qid}' must have positive estimated_minutes")
            total_minutes += mins
            minutes_by_category[cat] += mins
            count_by_category[cat] += 1
            minutes_by_act[q["act"]] += mins

            for pre in q["prerequisites"]:
                if pre not in quest_ids:
                    self.error(f"Quest '{qid}' unknown prerequisite '{pre}'")
            for qloc in q["locations"]:
                if qloc not in location_ids:
                    self.error(f"Quest '{qid}' unknown location '{qloc}'")
            for qnpc in q["npcs"]:
                if qnpc not in npc_ids:
                    self.error(f"Quest '{qid}' unknown NPC '{qnpc}'")
            for qenm in q["enemies"]:
                if qenm not in enemy_ids:
                    self.error(f"Quest '{qid}' unknown enemy '{qenm}'")
            for qveh in q["required_vehicles"]:
                if qveh not in vehicle_ids:
                    self.error(f"Quest '{qid}' unknown vehicle '{qveh}'")
            for qit in q["required_items"]:
                if qit not in item_ids:
                    self.error(f"Quest '{qid}' unknown item '{qit}'")
            for qlore in q["lore_unlocked"]:
                if qlore not in lore_ids:
                    self.error(f"Quest '{qid}' unknown lore_unlocked '{qlore}'")
            for wv in q["world_var_impacts"]:
                if wv not in world_var_ids:
                    self.error(f"Quest '{qid}' unknown world_var '{wv}'")

            # Strict paradigm validation for Lore-Driven Quests
            if cat == "lore_driven_quest":
                clues = q.get("required_lore_clues", [])
                steps = q.get("activation_steps", [])
                if not clues:
                    self.error(f"Lore-Driven Quest '{qid}' must define non-empty required_lore_clues")
                for cl in clues:
                    if cl not in lore_ids:
                        self.error(f"Lore-Driven Quest '{qid}' unknown required_lore_clue '{cl}'")
                if not steps:
                    self.error(f"Lore-Driven Quest '{qid}' must define non-empty activation_steps")
                for st in steps:
                    if st.get("verb") not in verb_ids:
                        self.error(f"Lore-Driven Quest '{qid}' step uses unknown verb '{st.get('verb')}'")
                    if st.get("item") not in item_ids:
                        self.error(f"Lore-Driven Quest '{qid}' step uses unknown item '{st.get('item')}'")
                    if st.get("location") not in location_ids:
                        self.error(f"Lore-Driven Quest '{qid}' step uses unknown location '{st.get('location')}'")
                    if st.get("time_slot") not in time_slots:
                        self.error(f"Lore-Driven Quest '{qid}' step uses unknown time_slot '{st.get('time_slot')}'")
                if not q.get("intentional_narration") or not q.get("accidental_narration"):
                    self.error(f"Lore-Driven Quest '{qid}' missing intentional/accidental narration")

            # Strict paradigm validation for NPC Status-Driven Quests
            elif cat == "npc_status_quest":
                giver = q.get("giver_npc_id")
                if giver not in npc_ids:
                    self.error(f"NPC Status Quest '{qid}' unknown giver_npc_id '{giver}'")
                sc = q.get("status_conditions", {})
                sreqs = sc.get("social_requirements", [])
                if not sreqs:
                    self.error(f"NPC Status Quest '{qid}' must specify social_requirements")
                for sr in sreqs:
                    if sr.get("npc_id") not in npc_ids:
                        self.error(f"NPC Status Quest '{qid}' unknown social_requirement npc_id '{sr.get('npc_id')}'")
                    if sr.get("axis") not in axis_ids:
                        self.error(f"NPC Status Quest '{qid}' unknown social_requirement axis '{sr.get('axis')}'")
                policy = q.get("continuity_policy")
                if policy not in ("npc_specific_exclusive", "path_unlock_with_fallback"):
                    self.error(f"NPC Status Quest '{qid}' invalid continuity_policy '{policy}'")
                alt_npc = q.get("alternate_unlock_npc_id")
                if policy == "path_unlock_with_fallback":
                    if alt_npc not in npc_ids:
                        self.error(f"NPC Status Quest '{qid}' missing valid alternate_unlock_npc_id '{alt_npc}'")
                    elif alt_npc == giver:
                        self.error(f"NPC Status Quest '{qid}' alternate_unlock_npc_id must differ from giver_npc_id")

            # Strict paradigm validation for Discovery-Driven Quests
            elif cat == "discovery_quest":
                dt = q.get("discovery_trigger")
                if not isinstance(dt, dict):
                    self.error(f"Discovery Quest '{qid}' missing discovery_trigger object")
                else:
                    if dt.get("location_id") not in location_ids:
                        self.error(f"Discovery Quest '{qid}' unknown discovery location '{dt.get('location_id')}'")
                    if dt.get("time_slot") is not None and dt.get("time_slot") not in time_slots:
                        self.error(f"Discovery Quest '{qid}' unknown discovery time_slot '{dt.get('time_slot')}'")
                    if dt.get("required_vehicle") is not None and dt.get("required_vehicle") not in vehicle_ids:
                        self.error(f"Discovery Quest '{qid}' unknown discovery vehicle '{dt.get('required_vehicle')}'")
                    if dt.get("trigger_item") is not None and dt.get("trigger_item") not in item_ids:
                        self.error(f"Discovery Quest '{qid}' unknown discovery trigger_item '{dt.get('trigger_item')}'")

        self._check_dag(
            {qid: q["prerequisites"] for qid, q in quests_by_id.items()},
            "Quest Prerequisites",
        )

        target_hours = float(quests_db.get("minimum_playtime_hours_target", 50.0))
        total_hours = total_minutes / 60.0
        if total_hours < target_hours:
            self.error(f"Total quest playtime {total_hours:.2f}h is below minimum target {target_hours:.2f}h")
        self.passed()

        # Plot twists & endings
        for tw in quests_db["plot_twists"]:
            tid = tw["id"]
            if tw["secret_from_npc"] not in npc_ids:
                self.error(f"Plot twist '{tid}' unknown secret_from_npc '{tw['secret_from_npc']}'")
            if tw["secret_to_npc"] not in npc_ids:
                self.error(f"Plot twist '{tid}' unknown secret_to_npc '{tw['secret_to_npc']}'")
            if tw["related_lore_id"] not in lore_ids:
                self.error(f"Plot twist '{tid}' unknown related_lore_id '{tw['related_lore_id']}'")
            if tw["trigger_quest_id"] not in quest_ids:
                self.error(f"Plot twist '{tid}' unknown trigger_quest_id '{tw['trigger_quest_id']}'")

        for end in quests_db["endings"]:
            eid = end["id"]
            reqs = end["requirements"]
            for rq in reqs["required_quests"]:
                if rq not in quest_ids:
                    self.error(f"Ending '{eid}' unknown required_quest '{rq}'")
            for ax in reqs["dominant_axes"]:
                if ax not in axis_ids:
                    self.error(f"Ending '{eid}' unknown dominant_axis '{ax}'")
        self.passed()

        # 10. Reactive World Events, World Mutations & Continuity Contracts (Anti-Soft-Lock)
        for se in reactive_db["surprise_events"]:
            sid = se["id"]
            for sloc in se["locations"]:
                if sloc not in location_ids:
                    self.error(f"Surprise event '{sid}' unknown location '{sloc}'")
            for ts in se["active_time_slots"]:
                if ts not in time_slots:
                    self.error(f"Surprise event '{sid}' unknown time_slot '{ts}'")
            for snpc in se["involved_npcs"]:
                if snpc not in npc_ids:
                    self.error(f"Surprise event '{sid}' unknown NPC '{snpc}'")
            if len(se.get("choices", [])) < 2:
                self.error(f"Surprise event '{sid}' must offer at least 2 player choices")

        for wm in reactive_db["world_mutation_rules"]:
            wid = wm["id"]
            for aloc in wm["affected_locations"]:
                if aloc not in location_ids:
                    self.error(f"World mutation rule '{wid}' unknown affected_location '{aloc}'")

        for cc in reactive_db["continuity_contracts"]:
            cid = cc["id"]
            if cc["milestone_quest_id"] not in quest_ids:
                self.error(f"Continuity contract '{cid}' unknown milestone_quest_id '{cc['milestone_quest_id']}'")
            if cc["primary_npc_id"] not in npc_ids:
                self.error(f"Continuity contract '{cid}' unknown primary_npc_id '{cc['primary_npc_id']}'")
            fbs = cc.get("fallback_npc_ids", [])
            if not fbs:
                self.error(f"Continuity contract '{cid}' must define at least 1 fallback NPC")
            for fnpc in fbs:
                if fnpc not in npc_ids:
                    self.error(f"Continuity contract '{cid}' unknown fallback NPC '{fnpc}'")
                elif fnpc == cc["primary_npc_id"]:
                    self.error(f"Continuity contract '{cid}' fallback NPC cannot equal primary NPC '{fnpc}'")
        self.passed()

        # 11. Gameplay Systems checks
        for mod in gameplay["modules"]:
            for v in mod["verbs"]:
                if v not in verb_ids:
                    self.error(f"Module '{mod['id']}' references unknown verb '{v}'")
        for rip in gameplay["ripple_rules"]:
            if rip["trigger_var"] not in world_var_ids:
                self.error(f"Ripple rule '{rip['id']}' references unknown world_var '{rip['trigger_var']}'")
        self.passed()

        # 11b. Branching Dialogues checks
        dialogues_db = self.db["dialogues"]
        dialogue_ids = self._register_ids(dialogues_db["dialogues"], "dialogue")
        for tree in dialogues_db["dialogues"]:
            tid = tree["id"]
            if tree["npc_id"] not in npc_ids:
                self.error(f"Dialogue '{tid}' references unknown npc_id '{tree['npc_id']}'")
            node_ids = {nd["id"] for nd in tree["nodes"]}
            if tree["entry_node"] not in node_ids:
                self.error(f"Dialogue '{tid}' missing entry_node '{tree['entry_node']}'")
            for nd in tree["nodes"]:
                if nd["speaker_npc"] not in npc_ids:
                    self.error(f"Dialogue '{tid}' node '{nd['id']}' unknown speaker '{nd['speaker_npc']}'")
                for opt in nd["options"]:
                    nxt = opt.get("next_node")
                    if nxt is not None and nxt not in node_ids:
                        self.error(f"Dialogue '{tid}' option '{opt['id']}' links to missing node '{nxt}'")
                    for eff in opt.get("effects", []):
                        etype = eff.get("type")
                        if etype == "discover_lore" and eff.get("lore_id") not in lore_ids:
                            self.error(f"Dialogue '{tid}' discovers unknown lore '{eff.get('lore_id')}'")
                        elif etype == "change_npc_stat":
                            if eff.get("npc") not in npc_ids:
                                self.error(f"Dialogue '{tid}' mutates unknown NPC '{eff.get('npc')}'")
                            if eff.get("axis") not in axis_ids:
                                self.error(f"Dialogue '{tid}' mutates unknown axis '{eff.get('axis')}'")
                        elif etype in ("set_world_var", "add_world_var_int") and eff.get("var") not in world_var_ids:
                            self.error(f"Dialogue '{tid}' mutates unknown world_var '{eff.get('var')}'")
                        elif etype in ("give_item", "remove_item") and eff.get("item") not in item_ids:
                            self.error(f"Dialogue '{tid}' references unknown item '{eff.get('item')}'")
        self.passed()

        # 12. Live Cartridge Synchronization (`world/world.json` <-> `lore/db/`)
        self._verify_world_cartridge_sync(
            time_slots=time_slots,
            location_ids=location_ids,
            faction_ids=faction_ids,
            item_ids=item_ids,
            lore_ids=lore_ids,
            npc_ids=npc_ids,
            quest_ids=quest_ids,
            twist_ids=twist_ids,
            dialogue_ids=dialogue_ids,
            axis_ids=axis_ids,
            world_var_ids=world_var_ids,
            module_ids=module_ids,
            verb_ids=verb_ids,
        )

        # 13. Global Forbidden Terms Scan across Lore DB
        self._scan_canon_guardrails(forbidden_tags)

        return self._build_report(
            metrics={
                "eras": len(era_ids),
                "historical_events": len(event_ids),
                "lore_nodes": len(lore_ids),
                "lore_edges": len(timeline["lore_edges"]),
                "regions": len(region_ids),
                "locations": len(location_ids),
                "hidden_discovery_locations": sum(1 for l in realm["locations"] if l.get("discovery_hidden")),
                "transit_routes": len(transit_ids),
                "factions": len(faction_ids),
                "items": len(item_ids),
                "vehicles": len(vehicle_ids),
                "enemies_and_hazards": len(enemy_ids),
                "npcs": len(npc_ids),
                "social_relations": len(npcs_db["relations"]),
                "dialogues": len(dialogue_ids),
                "quests_total": len(quest_ids),
                "quests_by_category": dict(count_by_category),
                "minutes_by_category": dict(minutes_by_category),
                "hours_by_category": {k: round(v / 60.0, 2) for k, v in minutes_by_category.items()},
                "hours_by_act": {f"act_{k}": round(v / 60.0, 2) for k, v in sorted(minutes_by_act.items())},
                "total_playtime_minutes": total_minutes,
                "total_playtime_hours": round(total_hours, 2),
                "plot_twists": len(twist_ids),
                "endings": len(ending_ids),
                "surprise_events": len(surprise_ids),
                "world_mutation_rules": len(mutation_ids),
                "npc_posture_tiers": len(posture_ids),
                "continuity_contracts": len(contract_ids),
            }
        )

    def _check_dag(self, graph: dict[str, list[str]], label: str) -> None:
        state: dict[str, int] = {}

        def dfs(node: str, stack: list[str]) -> None:
            state[node] = 1
            for nxt in graph.get(node, []):
                if nxt not in graph:
                    continue
                st = state.get(nxt, 0)
                if st == 1:
                    cycle = " -> ".join(stack[stack.index(nxt) :] + [nxt])
                    self.error(f"[{label}] Cycle detected: {cycle}")
                elif st == 0:
                    dfs(nxt, stack + [nxt])
            state[node] = 2

        for node in graph:
            if state.get(node, 0) == 0:
                dfs(node, [node])
        self.passed()

    def _verify_world_cartridge_sync(
        self,
        *,
        time_slots: set[str],
        location_ids: set[str],
        faction_ids: set[str],
        item_ids: set[str],
        lore_ids: set[str],
        npc_ids: set[str],
        quest_ids: set[str],
        twist_ids: set[str],
        dialogue_ids: set[str],
        axis_ids: set[str],
        world_var_ids: set[str],
        module_ids: set[str],
        verb_ids: set[str],
    ) -> None:
        manifest = self.world_json["manifest"]
        if manifest["world_id"] != self.db["theme"]["world_id"]:
            self.error("world.json world_id mismatch with theme_and_canon.json")
        if manifest["starting_location"] != self.db["theme"]["protagonist_canon"]["starting_location"]:
            self.error("world.json starting_location mismatch with protagonist_canon")
        for it in manifest["starting_items"]:
            if it not in item_ids:
                self.error(f"world.json starting_item '{it}' missing from items_and_crafting.json")
        if set(manifest["time_slots"]) != time_slots:
            self.error("world.json time_slots mismatch with theme_and_canon.json")
        for mod in manifest["enabled_modules"]:
            if mod not in module_ids:
                self.error(f"world.json enabled_module '{mod}' missing from gameplay_systems.json")
        for ax in manifest["social_axes"]:
            if ax["id"] not in axis_ids:
                self.error(f"world.json social_axis '{ax['id']}' missing from gameplay_systems.json")
        for wv in manifest["world_vars"]:
            if wv["id"] not in world_var_ids:
                self.error(f"world.json world_var '{wv['id']}' missing from gameplay_systems.json")
        for verb in manifest["action_verbs"]:
            if verb not in verb_ids:
                self.error(f"world.json action_verb '{verb}' missing from gameplay_systems.json")
        for loc in manifest["locations"]:
            if loc["id"] not in location_ids:
                self.error(f"world.json location '{loc['id']}' missing from realm_and_locations.json")
        for fac in manifest["factions"]:
            if fac["id"] not in faction_ids:
                self.error(f"world.json faction '{fac['id']}' missing from factions.json")

        for ln in self.world_json["lore"]["nodes"]:
            lid = ln["id"]
            is_compiled_ritual = lid.startswith("ritual_") and lid[len("ritual_") :] in quest_ids
            if lid not in lore_ids and not is_compiled_ritual:
                self.error(f"world.json lore node '{lid}' missing from timeline_and_backstory.json")

        db_npcs = {n["id"]: n for n in self.db["npcs"]["npcs"]}
        for wnpc in self.world_json["social"]["npcs"]:
            nid = wnpc["id"]
            if nid not in npc_ids:
                self.error(f"world.json NPC '{nid}' missing from npcs.json")
                continue
            dnpc = db_npcs[nid]
            for field in ("name", "role", "faction_id", "location_id", "initial_stats"):
                if wnpc.get(field) != dnpc.get(field):
                    self.error(
                        f"world.json NPC '{nid}' field '{field}' drifted from lore DB: "
                        f"{wnpc.get(field)!r} vs {dnpc.get(field)!r}"
                    )

        rust_relation_kinds = {"sibling", "rival", "mentor", "owes_debt", "secret_ally", "faction_peer", "spouse", "distrusts"}
        db_rel_pairs = {(r["from_npc"], r["to_npc"]) for r in self.db["npcs"]["relations"]}
        twist_pairs = {(t["secret_from_npc"], t["secret_to_npc"]) for t in self.db["quests"]["plot_twists"]}
        for wrel in self.world_json["social"]["relations"]:
            if wrel["kind"] not in rust_relation_kinds:
                self.error(f"world.json social relation uses invalid Rust kind '{wrel['kind']}'")
            pair = (wrel["from_npc"], wrel["to_npc"])
            if pair not in db_rel_pairs and pair not in twist_pairs:
                self.error(f"world.json social relation pair {pair} missing from npcs.json or plot_twists")

        for dlg in self.world_json.get("dialogues", []):
            if dlg["id"] not in dialogue_ids:
                self.error(f"world.json dialogue '{dlg['id']}' missing from dialogues.json")
        for st in self.world_json["silent_triggers"]:
            if st["id"] not in quest_ids:
                self.error(f"world.json silent_trigger '{st['id']}' missing from quests_and_story.json")
        for tw in self.world_json["plot_twists"]:
            if tw["id"] not in twist_ids:
                self.error(f"world.json plot_twist '{tw['id']}' missing from quests_and_story.json")

        # Validate canonical player_skills_and_equipment.json integrity
        se_db = self.db.get("skills_equip", {})
        slot_ids = {s["id"] for s in se_db.get("equipment_slots", [])}
        skill_graph: dict[str, list[str]] = {}
        all_skill_ids: set[str] = set()
        for br in se_db.get("skill_branches", []):
            if br.get("faction_affinity") not in faction_ids:
                self.error(f"Skill branch '{br.get('id')}' references unknown faction '{br.get('faction_affinity')}'")
            for sk in br.get("skills", []):
                all_skill_ids.add(sk["id"])
        for br in se_db.get("skill_branches", []):
            for sk in br.get("skills", []):
                pre = sk.get("prerequisite")
                if pre and pre not in all_skill_ids:
                    self.error(f"Skill '{sk['id']}' references unknown prerequisite '{pre}'")
                skill_graph[sk["id"]] = [pre] if pre else []
        self._check_dag(skill_graph, "skill_tree")

        for eq_id, eq_cfg in se_db.get("equippable_items", {}).items():
            if eq_id not in item_ids:
                self.error(f"Equippable item '{eq_id}' missing from items_and_crafting.json")
            if eq_cfg.get("slot") not in slot_ids:
                self.error(f"Equippable item '{eq_id}' uses unknown slot '{eq_cfg.get('slot')}'")
            if eq_cfg.get("active_verb") not in verb_ids:
                self.error(f"Equippable item '{eq_id}' uses unknown verb '{eq_cfg.get('active_verb')}'")
        self.passed()

    def _scan_canon_guardrails(self, forbidden_tags: set[str]) -> None:
        for ln in self.db["timeline"]["lore_nodes"]:
            bad = forbidden_tags.intersection(set(ln.get("tags", [])))
            if bad:
                self.error(f"Lore node '{ln['id']}' violates canon invariant with tags {sorted(bad)}")
        self.passed()

    def _build_report(self, metrics: dict[str, Any] | None = None) -> dict[str, Any]:
        return {
            "status": "PASS" if not self.errors else "FAIL",
            "checks_passed": self.checks_passed,
            "error_count": len(self.errors),
            "warning_count": len(self.warnings),
            "errors": self.errors,
            "warnings": self.warnings,
            "metrics": metrics or {},
        }

    def lookup(self, target_id: str) -> dict[str, Any] | None:
        if target_id not in self.entity_index:
            return None
        kind, payload = self.entity_index[target_id]
        inbound: list[str] = []
        for db_name, content in self.db.items():
            raw = json.dumps(content)
            if f'"{target_id}"' in raw:
                inbound.append(db_name)
        return {
            "id": target_id,
            "kind": kind,
            "referenced_in_databases": sorted(inbound),
            "record": payload,
        }


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify Canopy of Salt & Glass Lore Consistency Database")
    parser.add_argument("--summary", action="store_true", help="Print detailed metrics summary")
    parser.add_argument("--json-report", action="store_true", help="Emit JSON verification report")
    parser.add_argument("--lookup", metavar="ENTITY_ID", help="Inspect canonical record & cross-references for an ID")
    args = parser.parse_args()

    verifier = LoreConsistencyVerifier()
    report = verifier.run_all_checks()

    if args.lookup:
        found = verifier.lookup(args.lookup)
        if not found:
            print(f"[NOT FOUND] No canonical entity with id '{args.lookup}'", file=sys.stderr)
            return 1
        print(json.dumps(found, indent=2))
        return 0

    if args.json_report:
        print(json.dumps(report, indent=2))
        return 0 if report["status"] == "PASS" else 1

    print("=" * 74)
    print("CANOPY OF SALT & GLASS — LORE CONSISTENCY VERIFICATION REPORT (v2.0)")
    print("=" * 74)
    print(f"Status        : {report['status']}")
    print(f"Check Suites  : {report['checks_passed']} passed")
    print(f"Errors        : {report['error_count']}")
    print(f"Warnings      : {report['warning_count']}")

    if report["errors"]:
        print("\n[ERRORS]")
        for err in report["errors"]:
            print(f"  - {err}")

    if report["warnings"]:
        print("\n[WARNINGS]")
        for w in report["warnings"]:
            print(f"  - {w}")

    m = report["metrics"]
    if m and (args.summary or report["status"] == "PASS"):
        print("\n[CANONICAL DATABASE METRICS]")
        print(f"  Eras / Events      : {m['eras']} eras, {m['historical_events']} dated events (2075–3400 CE)")
        print(f"  Lore Graph         : {m['lore_nodes']} nodes, {m['lore_edges']} edges")
        print(f"  Realm Geography    : {m['regions']} regions, {m['locations']} locations ({m['hidden_discovery_locations']} hidden discovery zones), {m['transit_routes']} transit routes")
        print(f"  Factions & Cast    : {m['factions']} factions, {m['npcs']} reactive NPCs, {m['social_relations']} social edges")
        print(f"  Vehicles & Gear    : {m['vehicles']} vehicles & transit craft, {m['items']} canonical items/materials")
        print(f"  Bestiary & Hazards : {m['enemies_and_hazards']} non-violent threats & apex bosses")
        print(f"  Reactivity Engine  : {m['surprise_events']} surprise events, {m['world_mutation_rules']} world mutations, {m['npc_posture_tiers']} NPC postures, {m['continuity_contracts']} continuity contracts")
        print(f"  Narrative Twists   : {m['plot_twists']} major & regional plot twists, {m['endings']} canonical endings")
        print(f"  Quests Total       : {m['quests_total']} quests -> {m['total_playtime_hours']:.2f} hours ({m['total_playtime_minutes']} mins)")
        print("  Playtime Breakdown :")
        for cat, hrs in m["hours_by_category"].items():
            cnt = m["quests_by_category"][cat]
            print(f"    - {cat:20s}: {cnt:2d} quests | {hrs:5.2f} hrs")
        print("  Playtime by Act    :")
        for act_key, hrs in m["hours_by_act"].items():
            print(f"    - {act_key:20s}: {hrs:5.2f} hrs")

    print("=" * 74)
    return 0 if report["status"] == "PASS" else 1


if __name__ == "__main__":
    raise SystemExit(main())
