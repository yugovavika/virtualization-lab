FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

COPY app/requirements.txt /app/requirements.txt
RUN pip install --no-cache-dir -r /app/requirements.txt

RUN groupadd -g 10001 appuser \
    && useradd -u 10001 -g 10001 -m -s /usr/sbin/nologin appuser \
    && mkdir -p /app/data \
    && chown -R 10001:10001 /app/data

COPY app/app.py /app/app.py

USER 10001:10001

EXPOSE 8000

CMD ["python", "app.py"]
