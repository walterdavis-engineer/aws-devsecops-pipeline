import os
import logging

from flask import Flask, jsonify

logging.basicConfig(level=logging.INFO)

app = Flask(__name__)

APP_VERSION = os.environ.get("APP_VERSION", "1.0.0")


@app.route("/")
def index():
    app.logger.info("index requested")
    return jsonify(
        service="copious-devsecops-demo",
        status="ok",
        version=APP_VERSION,
    )


@app.route("/health")
def health():
    return jsonify(status="healthy"), 200


if __name__ == "__main__":
    # Binding to all interfaces is required inside a container. Not a finding here.
    port = int(os.environ.get("PORT", "8080"))
    app.run(host="0.0.0.0", port=port)  # nosec B104  nosemgrep: dev server only; container runs gunicorn
