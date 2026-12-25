import os
import json
from database import SessionLocal
import lab_content
import models


def upsert_lab(db, lab_id, lab_data, order) -> bool:
    """Insert or refresh one lab. Returns True when it is new."""
    lab = db.query(models.Lab).filter_by(id=lab_id).first()
    is_new = lab is None
    if is_new:
        db.add(models.Lab(id=lab_id, **lab_data))
    else:
        for key, value in lab_data.items():
            setattr(lab, key, value)

    # A new lab starts visible for every group. After that, visibility and order belong to the admin.
    for group in db.query(models.Group).all():
        if not db.query(models.GroupLab).filter_by(group_id=group.id, lab_id=lab_id).first():
            db.add(models.GroupLab(group_id=group.id, lab_id=lab_id, is_visible=True, unlock_order=order))
    return is_new


def sync_v3_labs(db) -> tuple:
    """CKA section labs (schema v3). Any number of questions is accepted."""
    added = updated = 0
    for lab_id in lab_content.list_v3_labs():
        content = lab_content.get_questions(lab_id)
        if not content:
            print(f"⚠️  {lab_id} cannot be read — skipping")
            continue
        meta, questions = content
        section = int(meta["section"])
        is_new = upsert_lab(db, lab_id, {
            "module_number": 100 + section,
            "module_title": f"CKA Section {section:02d}",
            "title": meta["title"],
            "difficulty": "advanced",
            "estimated_minutes": meta["time_limit_minutes"],
            "points": meta["total"],
            "category": "kubernetes",
            "subcategory": "cka",
            "description": f"{len(questions)} hands-on CKA tasks: {meta['title']}.",
        }, (100 + section) * 10)
        added += is_new
        updated += not is_new
    return added, updated


def sync_labs():
    db = SessionLocal()
    
    # Prefer the container mount; LABS_HOST_PATH is a host path (only used by
    # the lab-manager to rewrite bind mounts) and usually does not exist here.
    if os.path.exists("/labs-repo"):
        labs_dir = "/labs-repo"
    else:
        labs_dir = os.environ.get("LABS_HOST_PATH") or "./labs"
        if not os.path.exists(labs_dir):
            possible_paths = ["./labs", "../labs", "../../labs", "./labs-repo", "../labs-repo"]
            for path in possible_paths:
                if os.path.exists(path):
                    labs_dir = path
                    break

    print(f"🔍 Starting synchronization from: {labs_dir}")

    added = 0
    updated = 0
    skipped = 0

    for root, dirs, files in os.walk(labs_dir):
        if "docker-compose.yml" in files:
            if "metadata.json" not in files:
                print(f"⚠️  No metadata.json in {root} — skipping")
                skipped += 1
                continue
                
            try:
                with open(os.path.join(root, "metadata.json"), "r") as f:
                    meta = json.load(f)
                
                lab_id = meta["id"]
                lab_data = {
                    "module_number": meta.get("module_number", 0),
                    "module_title": meta.get("module_title", ""),
                    "title": meta.get("title", ""),
                    "difficulty": meta.get("difficulty", "beginner"),
                    "estimated_minutes": meta.get("estimated_minutes", 15),
                    "points": meta.get("points", 100),
                    "category": meta.get("category", ""),
                    "subcategory": meta.get("subcategory", ""),
                    "scenario": meta.get("scenario", ""),
                    "symptoms": json.dumps(meta.get("symptoms", [])),
                    "mission": meta.get("mission", ""),
                    "verification_command": meta.get("verification_command", ""),
                    "hints": json.dumps(meta.get("hints", [])),
                    "acceptance_criteria": json.dumps(meta.get("acceptance_criteria", [])),
                    "solution": ""
                }
                
                # Read README.md into description
                readme_path = os.path.join(root, "README.md")
                if os.path.exists(readme_path):
                    with open(readme_path, "r") as rf:
                        lab_data["description"] = rf.read()
                
                # Read SOLUTION.md into solution
                solution_path = os.path.join(root, "SOLUTION.md")
                if os.path.exists(solution_path):
                    with open(solution_path, "r") as sf:
                        lab_data["solution"] = sf.read()

                # Read check.sh into verification_script if it exists in the model
                if hasattr(models.Lab, 'verification_script'):
                    check_path = os.path.join(root, "check.sh")
                    if os.path.exists(check_path):
                        with open(check_path, "r") as cf:
                            lab_data["verification_script"] = cf.read()
                        
                try:
                    lab_num = int(lab_id.split('-')[3])
                except Exception:
                    lab_num = 1
                if upsert_lab(db, lab_id, lab_data, meta.get("module_number", 1) * 10 + lab_num):
                    added += 1
                else:
                    updated += 1

            except Exception as e:
                print(f"Error parsing metadata in {root}: {e}")
                skipped += 1

    v3_added, v3_updated = sync_v3_labs(db)
    added += v3_added
    updated += v3_updated
    db.commit()
    db.close()
    
    print("\n=== Sync Summary ===")
    print(f"✅ Added:   {added}")
    print(f"🔄 Updated: {updated}")
    print(f"⏭ Skipped: {skipped}")
    print(f"🎉 Synced {added + updated} labs ({added} inserted, {updated} updated)")

if __name__ == "__main__":
    sync_labs()

