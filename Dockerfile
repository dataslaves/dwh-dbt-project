FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /workspace

RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential git \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt requirements.txt
RUN pip install --no-cache-dir -r requirements.txt

COPY packages.yml packages.yml

# Patch dbt-trino adapters macros (persist_docs null-safe + skip table_format for temp)
COPY docker/patches/dbt_trino_adapters.sql /usr/local/lib/python3.12/site-packages/dbt/include/trino/macros/adapters.sql

CMD ["bash"]
