from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from database import get_db
import models
from dependencies import redis_client, require_admin
from routers.sessions import stop_job

router = APIRouter()

@router.get("")
def get_environments(db: Session = Depends(get_db), admin=Depends(require_admin)):
    sessions = db.query(models.LabSession).filter(models.LabSession.status == "running").all()
    res = []
    for s in sessions:
        res.append({
            "session_id": s.id,
            "student_name": s.student.full_name,
            "lab_title": s.lab.title if s.lab else s.lab_id,
            "started_at": s.started_at,
            "expires_at": s.expires_at,
            "container_name": s.container_name,
            "status": "running"
        })
    return res

@router.delete("/{container_name}")
def kill_environment(container_name: str, db: Session = Depends(get_db), admin=Depends(require_admin)):
    # The backend has no Docker socket: the lab-manager stops the whole environment.
    sessions = db.query(models.LabSession).filter_by(container_name=container_name).all()
    jobs = [stop_job(s) for s in sessions]
    for s in sessions:
        s.status = "killed"
    db.commit()
    for job in jobs:
        redis_client.lpush("lab_jobs", job)
    import settings_service
    settings_service.write_audit(db, admin.get("email", "admin"), "environment.kill", container_name, None)
    return {"status": "killed"}
