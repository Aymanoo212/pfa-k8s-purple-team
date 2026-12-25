from flask import Flask, jsonify
import os

app = Flask(__name__)

# Secret lu dynamiquement depuis un volume/Secret Kubernetes chiffré
JWT_SECRET = os.getenv("JWT_SECRET", "")

@app.route("/")
def index():
    return jsonify({
        "service": "Backend API PFA (Hardened v2)",
        "status": "running",
        "db_host": os.getenv("DB_HOST", "not-set")
    })

@app.route("/health")
def health():
    return "OK", 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
