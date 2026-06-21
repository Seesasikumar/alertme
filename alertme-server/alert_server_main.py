from fastapi import FastAPI, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy import create_engine, Column, Integer, String, Float
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker, Session
from typing import List

# --- DATABASE SETUP ---
# Update this string with your actual PostgreSQL user, password, host, and database name
DATABASE_URL = "postgresql://postgres:payanam@localhost:5432/alertme"

engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# SQLAlchemy Model (Database Table)
class AlertModel(Base):
    __tablename__ = "alertdetails"

    id = Column(Integer, primary_key=True, index=True)
    alertname = Column(String, index=True)
    frequency_secs = Column(Integer)
    beeps = Column(Integer)

# Create the tables in PostgreSQL if they don't exist yet
Base.metadata.create_all(bind=engine)


# --- FASTAPI SETUP ---
app = FastAPI(title="PostgreSQL Alert Logger API")

# Dependency to get the database session
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


# --- PYDANTIC SCHEMAS ---
class AlertCreate(BaseModel):
    alertname: str
    frequency_secs: int
    beeps: int

class AlertResponse(AlertCreate):
    id: int

    class Config:
        from_attributes = True


# --- API ENDPOINTS ---

@app.post("/alerts/", response_model=AlertResponse, status_code=201)
def create_alert(alert: AlertCreate, db: Session = Depends(get_db)):
    """
    Insert a new alert into the PostgreSQL database.
    """
    db_alert = AlertModel(
        alertname=alert.alertname,
        frequency_secs=alert.frequency_secs,
        beeps=alert.beeps
    )
    db.add(db_alert)
    db.commit()
    db.refresh(db_alert)
    return db_alert

@app.get("/alerts/", response_model=List[AlertResponse])
def get_alerts(db: Session = Depends(get_db)):
    """
    Fetch all alerts from the PostgreSQL database.
    """
    return db.query(AlertModel).all()