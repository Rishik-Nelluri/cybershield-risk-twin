# app.py
from flask import Flask, request, jsonify
from flask_cors import CORS
from engine import calculate_risk_score

app = Flask(__name__)
CORS(app)

@app.route("/api/v1/health", methods=["GET"])
def health():
    return jsonify({
        "status": "healthy",
        "service": "CyberShield Engine"
    }), 200

@app.route("/api/v1/assess", methods=["POST"])
def assess_risk():
    data = request.get_json()
    if not data:
        return jsonify({"error": "No data provided"}), 400

    assessment = calculate_risk_score(data)
    return jsonify({
        "status": "success",
        "data": assessment
    }), 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)