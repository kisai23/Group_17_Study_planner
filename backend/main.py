
import os
import mysql.connector
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

load_dotenv()

app = FastAPI(title="My Study Planner API")

# Allow Flutter Web to communicate with the backend.
# This is for local development.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# Connect to the MySQL database.
def get_connection():
    return mysql.connector.connect(
        host=os.getenv("DB_HOST", "127.0.0.1"),
        port=int(os.getenv("DB_PORT", "3306")),
        user=os.getenv("DB_USER", "root"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME", "study_planner_db")
    )

# Structure of a new goal.
class GoalCreate(BaseModel):
    subject: str = Field(min_length=1, max_length=150)
    hours: int = Field(gt=0)
    done: bool = False

# Structure for updating a goal.
class GoalUpdate(BaseModel):
    done: bool

@app.get("/")
def home():
    return {"message": "My Study Planner Backend is running"}

# READ: Get all goals.
@app.get("/goals")
def get_goals():
    connection = get_connection()
    cursor = connection.cursor(dictionary=True)

    try:
        cursor.execute(
            "SELECT id, subject, hours, done FROM goals ORDER BY id ASC"
        )

        goals = cursor.fetchall()

        for goal in goals:
            goal["done"] = bool(goal["done"])

        return goals

    finally:
        cursor.close()
        connection.close()

# CREATE: Save a new goal.
@app.post("/goals", status_code=201)
def add_goal(goal: GoalCreate):
    connection = get_connection()
    cursor = connection.cursor()

    try:
        cursor.execute(
            "INSERT INTO goals (subject, hours, done) VALUES (%s, %s, %s)",
            (goal.subject, goal.hours, goal.done)
        )

        connection.commit()

        return {
            "id": cursor.lastrowid,
            "message": "Goal saved successfully"
        }

    finally:
        cursor.close()
        connection.close()

# UPDATE: Change goal completion status.
@app.put("/goals/{goal_id}")
def update_goal(goal_id: int, goal: GoalUpdate):
    connection = get_connection()
    cursor = connection.cursor()

    try:
        cursor.execute(
            "UPDATE goals SET done = %s WHERE id = %s",
            (goal.done, goal_id)
        )

        connection.commit()

        if cursor.rowcount == 0:
            check = connection.cursor()
            check.execute(
                "SELECT id FROM goals WHERE id = %s",
                (goal_id,)
            )
            exists = check.fetchone()
            check.close()

            if not exists:
                raise HTTPException(
                    status_code=404,
                    detail="Goal not found"
                )

        return {"message": "Goal updated successfully"}

    finally:
        cursor.close()
        connection.close()

# DELETE: Remove a goal.
@app.delete("/goals/{goal_id}")
def delete_goal(goal_id: int):
    connection = get_connection()
    cursor = connection.cursor()

    try:
        cursor.execute(
            "DELETE FROM goals WHERE id = %s",
            (goal_id,)
        )

        connection.commit()

        if cursor.rowcount == 0:
            raise HTTPException(
                status_code=404,
                detail="Goal not found"
            )

        return {"message": "Goal deleted successfully"}

    finally:
        cursor.close()
        connection.close()
