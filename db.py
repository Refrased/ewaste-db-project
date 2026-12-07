import mysql.connector

DB_CONFIG = {
    "host": "localhost",
    "user": "root",
    "password": "your_password",
    "database": "ewaste_db",
}

def get_connection():
    return mysql.connector.connect(**DB_CONFIG)