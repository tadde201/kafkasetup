-- Databricks notebook source
---Tadde test

CREATE OR REPLACE TEMP VIEW medical_claim_data
AS 
SELECT  path,
content
FROM  read_files('/Volumes/workspace/default/idp/sample_medical_claim.pdf')

-- COMMAND ----------

select * from medical_claim_data;

select path,
 len(content) as content_length
from medical_claim_data

-- COMMAND ----------

CREATE OR REPLACE TEMP VIEW parsed_doc
AS 
SELECT 
  path,
  ai_parse_document(content) AS parsed_content
FROM medical_claim_data

-- COMMAND ----------

select * from parsed_doc

-- COMMAND ----------



-- COMMAND ----------



-- COMMAND ----------



-- COMMAND ----------



-- COMMAND ----------



-- COMMAND ----------



-- COMMAND ----------



-- COMMAND ----------



-- COMMAND ----------

-- DBTITLE 1,Extract structured medical claim data
WITH parsed_claim AS (
  SELECT
    path,
    ai_parse_document(content, MAP('version', '2.0')) AS parsed_content
  FROM medical_claim_data
)
SELECT
  path,
  ai_extract(
    parsed_content,
    '{
      "claim_number": {"type": "string", "description": "Unique claim identifier or claim ID"},
      "patient_info": {
        "type": "object",
        "description": "Patient demographic information",
        "properties": {
          "name": {"type": "string", "description": "Patient full name"},
          "patient_id": {"type": "string", "description": "Patient ID or member number"},
          "date_of_birth": {"type": "string", "description": "Date of birth in YYYY-MM-DD format"},
          "gender": {"type": "string", "description": "Patient gender"}
        }
      },
      "provider_info": {
        "type": "object",
        "description": "Healthcare provider information",
        "properties": {
          "name": {"type": "string", "description": "Provider or facility name"},
          "npi": {"type": "string", "description": "National Provider Identifier"},
          "address": {"type": "string", "description": "Provider address"}
        }
      },
      "service_date": {"type": "string", "description": "Date of service in YYYY-MM-DD format"},
      "diagnosis_codes": {
        "type": "array",
        "description": "List of diagnosis codes (ICD-10 codes)",
        "items": {
          "type": "string"
        }
      },
      "procedure_codes": {
        "type": "array",
        "description": "List of procedure codes (CPT/HCPCS codes)",
        "items": {
          "type": "object",
          "properties": {
            "code": {"type": "string", "description": "Procedure code"},
            "description": {"type": "string", "description": "Procedure description"}
          }
        }
      },
      "financial_details": {
        "type": "object",
        "description": "Financial information for the claim",
        "properties": {
          "billed_amount": {"type": "number", "description": "Total amount billed"},
          "allowed_amount": {"type": "number", "description": "Insurance allowed amount"},
          "paid_amount": {"type": "number", "description": "Amount paid by insurance"},
          "patient_responsibility": {"type": "number", "description": "Amount patient owes"}
        }
      }
    }',
    MAP('version', '2.0', 'instructions', 'Extract all relevant fields from this medical claim document. Include patient demographics, provider details, diagnosis and procedure codes, service dates, and financial amounts.')
  ) AS claim_data
FROM parsed_claim

-- COMMAND ----------

-- DBTITLE 1,Flatten claim data into table format
WITH parsed_claim AS (
  SELECT
    path,
    ai_parse_document(content, MAP('version', '2.0')) AS parsed_content
  FROM medical_claim_data
),
extracted_data AS (
  SELECT
    path,
    ai_extract(
      parsed_content,
      '{
        "claim_number": {"type": "string"},
        "patient_info": {
          "type": "object",
          "properties": {
            "name": {"type": "string"},
            "patient_id": {"type": "string"},
            "date_of_birth": {"type": "string"},
            "gender": {"type": "string"}
          }
        },
        "provider_info": {
          "type": "object",
          "properties": {
            "name": {"type": "string"},
            "npi": {"type": "string"},
            "address": {"type": "string"}
          }
        },
        "service_date": {"type": "string"},
        "diagnosis_codes": {
          "type": "array",
          "items": {"type": "string"}
        },
        "procedure_codes": {
          "type": "array",
          "items": {
            "type": "object",
            "properties": {
              "code": {"type": "string"},
              "description": {"type": "string"}
            }
          }
        },
        "financial_details": {
          "type": "object",
          "properties": {
            "billed_amount": {"type": "number"},
            "allowed_amount": {"type": "number"},
            "paid_amount": {"type": "number"},
            "patient_responsibility": {"type": "number"}
          }
        }
      }',
      MAP('version', '2.0', 'instructions', 'Extract all relevant fields from this medical claim document.')
    ) AS claim_data
  FROM parsed_claim
)
SELECT
  claim_data:response:claim_number::string AS claim_number,
  claim_data:response:patient_info:name::string AS patient_name,
  claim_data:response:patient_info:patient_id::string AS patient_id,
  claim_data:response:patient_info:date_of_birth::string AS patient_dob,
  claim_data:response:patient_info:gender::string AS patient_gender,
  claim_data:response:provider_info:name::string AS provider_name,
  claim_data:response:provider_info:npi::string AS provider_npi,
  claim_data:response:provider_info:address::string AS provider_address,
  claim_data:response:service_date::string AS service_date,
  claim_data:response:diagnosis_codes AS diagnosis_codes,
  claim_data:response:procedure_codes AS procedure_codes,
  claim_data:response:financial_details:billed_amount::double AS billed_amount,
  claim_data:response:financial_details:allowed_amount::double AS allowed_amount,
  claim_data:response:financial_details:paid_amount::double AS paid_amount,
  claim_data:response:financial_details:patient_responsibility::double AS patient_responsibility
FROM extracted_data

-- COMMAND ----------

-- DBTITLE 1,Display all text and table content
WITH parsed_doc AS (
  SELECT
    path,
    ai_parse_document(content, MAP('version', '2.0')) AS parsed
  FROM medical_claim_data
),
elements_exploded AS (
  SELECT
    path,
    posexplode(try_cast(parsed:document:elements AS ARRAY<VARIANT>)) AS (pos, element)
  FROM parsed_doc
)
SELECT
  path,
  element:id::int AS element_id,
  element:type::string AS element_type,
  element:content::string AS content,
  element:confidence::double AS confidence
FROM elements_exploded
ORDER BY pos

-- COMMAND ----------

-- DBTITLE 1,Parse all raw content from PDF
WITH parsed_doc AS (
  SELECT
    path,
    ai_parse_document(content, MAP('version', '2.0')) AS parsed
  FROM medical_claim_data
)
SELECT
  path,
  parsed:document:pages AS pages,
  parsed:document:elements AS elements,
  parsed:metadata AS metadata
FROM parsed_doc

-- COMMAND ----------

-- DBTITLE 1,Verify exported table
SELECT * FROM workspace.default.medical_claims

-- COMMAND ----------

-- DBTITLE 1,Query medical claims table
-- View all claims with exploded diagnosis codes
SELECT 
  claim_number,
  patient_name,
  provider_name,
  service_date,
  explode(try_cast(diagnosis_codes AS ARRAY<STRING>)) AS diagnosis_code,
  billed_amount,
  paid_amount
FROM workspace.default.medical_claims;


-- Summary by provider
SELECT 
  provider_name,
  COUNT(*) AS total_claims,
  SUM(billed_amount) AS total_billed,
  SUM(paid_amount) AS total_paid,
  AVG(billed_amount) AS avg_billed,
  AVG(paid_amount) AS avg_paid
FROM workspace.default.medical_claims
GROUP BY provider_name;


-- View procedure details
SELECT 
  claim_number,
  patient_name,
  service_date,
  explode(try_cast(procedure_codes AS ARRAY<VARIANT>)) AS procedure
FROM workspace.default.medical_claims

-- COMMAND ----------

-- DBTITLE 1,Export to permanent table
CREATE OR REPLACE TABLE workspace.default.medical_claims AS
WITH parsed_claim AS (
  SELECT
    path,
    ai_parse_document(content, MAP('version', '2.0')) AS parsed_content
  FROM medical_claim_data
),
extracted_data AS (
  SELECT
    path,
    ai_extract(
      parsed_content,
      '{
        "claim_number": {"type": "string"},
        "patient_info": {
          "type": "object",
          "properties": {
            "name": {"type": "string"},
            "patient_id": {"type": "string"},
            "date_of_birth": {"type": "string"},
            "gender": {"type": "string"}
          }
        },
        "provider_info": {
          "type": "object",
          "properties": {
            "name": {"type": "string"},
            "npi": {"type": "string"},
            "address": {"type": "string"}
          }
        },
        "service_date": {"type": "string"},
        "diagnosis_codes": {
          "type": "array",
          "items": {"type": "string"}
        },
        "procedure_codes": {
          "type": "array",
          "items": {
            "type": "object",
            "properties": {
              "code": {"type": "string"},
              "description": {"type": "string"}
            }
          }
        },
        "financial_details": {
          "type": "object",
          "properties": {
            "billed_amount": {"type": "number"},
            "allowed_amount": {"type": "number"},
            "paid_amount": {"type": "number"},
            "patient_responsibility": {"type": "number"}
          }
        }
      }',
      MAP('version', '2.0', 'instructions', 'Extract all relevant fields from this medical claim document.')
    ) AS claim_data
  FROM parsed_claim
)
SELECT
  claim_data:response:claim_number::string AS claim_number,
  claim_data:response:patient_info:name::string AS patient_name,
  claim_data:response:patient_info:patient_id::string AS patient_id,
  claim_data:response:patient_info:date_of_birth::string AS patient_dob,
  claim_data:response:patient_info:gender::string AS patient_gender,
  claim_data:response:provider_info:name::string AS provider_name,
  claim_data:response:provider_info:npi::string AS provider_npi,
  claim_data:response:provider_info:address::string AS provider_address,
  claim_data:response:service_date::string AS service_date,
  claim_data:response:diagnosis_codes AS diagnosis_codes,
  claim_data:response:procedure_codes AS procedure_codes,
  claim_data:response:financial_details:billed_amount::double AS billed_amount,
  claim_data:response:financial_details:allowed_amount::double AS allowed_amount,
  claim_data:response:financial_details:paid_amount::double AS paid_amount,
  claim_data:response:financial_details:patient_responsibility::double AS patient_responsibility,
  current_timestamp() AS processed_timestamp
FROM extracted_data