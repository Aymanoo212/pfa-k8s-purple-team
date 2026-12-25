FROM python:3.11-alpine
RUN adduser -D -u 10001 appuser
WORKDIR /app
RUN pip install --no-cache-dir --upgrade pip flask==3.0.3
COPY --chown=appuser:appuser app.py .
USER 10001
EXPOSE 5000
CMD ["python", "app.py"]
