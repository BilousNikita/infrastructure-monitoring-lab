FROM python:3.12-slim
RUN useradd --create-home appuser
WORKDIR /app
COPY receiver.py .
USER appuser
EXPOSE 5001
CMD ["python", "-u", "receiver.py"]