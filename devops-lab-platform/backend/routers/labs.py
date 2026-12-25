from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from database import get_db
import models
import settings_service
from dependencies import get_current_student, rate_limit_student

router = APIRouter()
NO_GROUP = "Your account is not in a group yet, so no labs are open to you. Ask your administrator to add you."


def visible_lab_ids(db: Session, student) -> set:
    rows = db.query(models.GroupLab.lab_id).filter_by(group_id=student.group_id, is_visible=True)
    return {lab_id for lab_id, in rows}


def lab_lock(student, lab: models.Lab, visible: set) -> str | None:
    """Why this learner cannot start a lab: "group", "plan" or None.
    The group comes first, because paying would not open a hidden lab."""
    if lab.id not in visible:
        return "group"
    if lab.module_number != 1 and not settings_service.is_paid(student.subscription_tier):
        return "plan"
    return None


@router.get("")
def get_student_labs(db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    if not student.group_id:
        return []
    
    group_labs = db.query(models.GroupLab).filter_by(group_id=student.group_id, is_visible=True).order_by(models.GroupLab.unlock_order).all()
    
    res = []
    for gl in group_labs:
        lab = gl.lab
        # Check if done
        best_sub = db.query(models.Submission).filter_by(student_id=student.id, lab_id=lab.id, passed=True).order_by(models.Submission.score.desc()).first()
        status = "done" if best_sub else "start"
        
        # Simplified lock logic: just assume previous is done if strict order is required.
        # For now, just return them ordered.
        res.append({
            "id": lab.id,
            "module_number": lab.module_number,
            "module_title": lab.module_title,
            "title": lab.title,
            "difficulty": lab.difficulty,
            "estimated_minutes": lab.estimated_minutes,
            "points": lab.points,
            "status": status,
            "score": best_sub.score if best_sub else 0
        })
    return res

@router.get("/{lab_id}")
def get_lab_detail(lab_id: str, db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    if not student.group_id: raise HTTPException(403, NO_GROUP)
    gl = db.query(models.GroupLab).filter_by(group_id=student.group_id, lab_id=lab_id, is_visible=True).first()
    if not gl: raise HTTPException(404, "Lab not visible")
    
    lab = gl.lab
    import json
    
    symptoms = []
    if lab.symptoms:
        try:
            symptoms = json.loads(lab.symptoms)
        except:
            symptoms = ["Various errors and misconfigurations."]
    else:
        symptoms = ["Various errors and misconfigurations."]
        
    acceptance_criteria = []
    if lab.acceptance_criteria:
        try:
            acceptance_criteria = json.loads(lab.acceptance_criteria)
        except:
            pass

    # Check if student has passed the lab
    passed = db.query(models.Submission).filter_by(student_id=student.id, lab_id=lab_id, passed=True).first() is not None

    return {
        "id": lab.id,
        "title": lab.title,
        "category": lab.category,
        "module": f"Module {lab.module_number}: {lab.module_title}",
        "difficulty": lab.difficulty,
        "estimated_minutes": lab.estimated_minutes,
        "points": lab.points,
        "scenario": lab.scenario or lab.description or "Resolve the issues as requested.",
        "symptoms": symptoms,
        "mission": lab.mission or "Fix the environment and ensure the check script passes.",
        "acceptance_criteria": acceptance_criteria,
        "passed": passed
    }

@router.get("/{lab_id}/solution")
def get_lab_solution(lab_id: str, db: Session = Depends(get_db), student=Depends(rate_limit_student)):
    if not student.group_id: raise HTTPException(403, NO_GROUP)
    gl = db.query(models.GroupLab).filter_by(group_id=student.group_id, lab_id=lab_id, is_visible=True).first()
    if not gl: raise HTTPException(404, "Lab not visible")
    
    # Check if student has passed the lab
    passed = db.query(models.Submission).filter_by(student_id=student.id, lab_id=lab_id, passed=True).first() is not None
    if not passed:
        raise HTTPException(403, "You must complete the lab first to view the solution walkthrough.")
        
    return {"solution": gl.lab.solution or "No solution walkthrough available for this lab."}
