/* ======================================
   Hospital Management System
   File: 04_database_audit.sql
   Description: Database audit and health-check
                queries. Count all tables, verify
                relationships, monitor stock and
                room utilization.
   Author:  Database Architect
   Date:    2026-07-16
   Database: Oracle (PL/SQL)
   ====================================== */

SET SERVEROUTPUT ON;

/* ======================================
   Section 1: Table Row Counts
   (Quick overview of all table sizes)
   ====================================== */

-- Description: Row count for every table in the schema
SELECT 'PATIENTS'             AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM PATIENTS
UNION ALL
SELECT 'DOCTORS',                    COUNT(*) FROM DOCTORS
UNION ALL
SELECT 'DEPARTMENTS',                COUNT(*) FROM DEPARTMENTS
UNION ALL
SELECT 'DOCTOR_SPECIALTIES',         COUNT(*) FROM DOCTOR_SPECIALTIES
UNION ALL
SELECT 'MEDICINES',                  COUNT(*) FROM MEDICINES
UNION ALL
SELECT 'MEDICINE_CATEGORIES',        COUNT(*) FROM MEDICINE_CATEGORIES
UNION ALL
SELECT 'ROOMS',                      COUNT(*) FROM ROOMS
UNION ALL
SELECT 'APPOINTMENTS',               COUNT(*) FROM APPOINTMENTS
UNION ALL
SELECT 'PATIENT_VISITS',             COUNT(*) FROM PATIENT_VISITS
UNION ALL
SELECT 'PRESCRIPTIONS',              COUNT(*) FROM PRESCRIPTIONS
UNION ALL
SELECT 'PRESCRIPTION_ITEMS',         COUNT(*) FROM PRESCRIPTION_ITEMS
UNION ALL
SELECT 'ADMISSIONS',                 COUNT(*) FROM ADMISSIONS
UNION ALL
SELECT 'APPOINTMENT_STATUSES',       COUNT(*) FROM APPOINTMENT_STATUSES;

/* ======================================
   Section 2: Relationship Integrity
   (Verify foreign key coverage)
   ====================================== */

-- Description: Appointments with valid patient, doctor, and status references
SELECT COUNT(*) AS VALID_APPOINTMENTS
FROM APPOINTMENTS A
JOIN PATIENTS P             ON A.PATIENT_ID = P.PATIENT_ID
JOIN DOCTORS D              ON A.DOCTOR_ID  = D.DOCTOR_ID
JOIN APPOINTMENT_STATUSES S ON A.STATUS_ID  = S.STATUS_ID;

-- Description: Visits with valid appointment, patient, and doctor references
SELECT COUNT(*) AS VALID_VISITS
FROM PATIENT_VISITS V
JOIN APPOINTMENTS A ON V.APPOINTMENT_ID = A.APPOINTMENT_ID
JOIN PATIENTS P     ON V.PATIENT_ID     = P.PATIENT_ID
JOIN DOCTORS D      ON V.DOCTOR_ID      = D.DOCTOR_ID;

-- Description: Prescriptions with valid visit, patient, and doctor references
SELECT COUNT(*) AS VALID_PRESCRIPTIONS
FROM PRESCRIPTIONS PR
JOIN PATIENT_VISITS V ON PR.VISIT_ID   = V.VISIT_ID
JOIN PATIENTS P       ON PR.PATIENT_ID = P.PATIENT_ID
JOIN DOCTORS D        ON PR.DOCTOR_ID  = D.DOCTOR_ID;

-- Description: Prescription items with valid prescription and medicine references
SELECT COUNT(*) AS VALID_PRESCRIPTION_ITEMS
FROM PRESCRIPTION_ITEMS PI
JOIN PRESCRIPTIONS PR ON PI.PRESCRIPTION_ID = PR.PRESCRIPTION_ID
JOIN MEDICINES M      ON PI.MEDICINE_ID     = M.MEDICINE_ID;

-- Description: Admissions with valid patient, doctor, and room references
SELECT COUNT(*) AS VALID_ADMISSIONS
FROM ADMISSIONS A
JOIN PATIENTS P ON A.PATIENT_ID = P.PATIENT_ID
JOIN DOCTORS D  ON A.DOCTOR_ID  = D.DOCTOR_ID
JOIN ROOMS R    ON A.ROOM_ID    = R.ROOM_ID;

-- Description: Doctors with valid department and specialty references
SELECT COUNT(*) AS VALID_DOCTORS
FROM DOCTORS D
JOIN DEPARTMENTS DEP      ON D.DEPARTMENT_ID = DEP.DEPARTMENT_ID
JOIN DOCTOR_SPECIALTIES S ON D.SPECIALTY_ID  = S.SPECIALTY_ID;

-- Description: Medicines with valid category references
SELECT COUNT(*) AS VALID_MEDICINES
FROM MEDICINES M
JOIN MEDICINE_CATEGORIES C ON M.CATEGORY_ID = C.CATEGORY_ID;

/* ======================================
   Section 3: Stock Monitoring
   ====================================== */

-- Description: Medicines currently below reorder level (need restocking)
SELECT MEDICINE_NAME,
       CURRENT_STOCK,
       REORDER_LEVEL,
       (REORDER_LEVEL - CURRENT_STOCK) AS SHORTAGE
FROM MEDICINES
WHERE CURRENT_STOCK < REORDER_LEVEL
ORDER BY SHORTAGE DESC;

-- Description: Medicines with zero stock (critical)
SELECT MEDICINE_NAME, CATEGORY_ID, UNIT
FROM MEDICINES
WHERE CURRENT_STOCK = 0;

/* ======================================
   Section 4: Room Utilization
   ====================================== */

-- Description: Room status distribution (Available / Occupied / Maintenance)
SELECT STATUS, COUNT(*) AS ROOM_COUNT
FROM ROOMS
GROUP BY STATUS
ORDER BY STATUS;

-- Description: Room type utilization breakdown
SELECT ROOM_TYPE,
       COUNT(*) AS TOTAL,
       SUM(CASE WHEN STATUS = 'Available'   THEN 1 ELSE 0 END) AS AVAILABLE,
       SUM(CASE WHEN STATUS = 'Occupied'    THEN 1 ELSE 0 END) AS OCCUPIED,
       SUM(CASE WHEN STATUS = 'Maintenance' THEN 1 ELSE 0 END) AS MAINTENANCE
FROM ROOMS
GROUP BY ROOM_TYPE
ORDER BY ROOM_TYPE;

/* ======================================
   Section 5: Appointment Audit
   ====================================== */

-- Description: Appointments per department with doctor count
SELECT D.DEPARTMENT_NAME,
       COUNT(A.APPOINTMENT_ID)          AS APPT_COUNT,
       COUNT(DISTINCT A.DOCTOR_ID)      AS UNIQUE_DOCTORS
FROM APPOINTMENTS A
JOIN DOCTORS DOC   ON A.DOCTOR_ID = DOC.DOCTOR_ID
JOIN DEPARTMENTS D ON DOC.DEPARTMENT_ID = D.DEPARTMENT_ID
GROUP BY D.DEPARTMENT_NAME
ORDER BY APPT_COUNT DESC;

-- Description: Appointment status summary
SELECT S.STATUS_NAME,
       COUNT(A.APPOINTMENT_ID) AS COUNT
FROM APPOINTMENT_STATUSES S
LEFT JOIN APPOINTMENTS A ON S.STATUS_ID = A.STATUS_ID
GROUP BY S.STATUS_NAME
ORDER BY COUNT DESC;

/* ======================================
   Section 6: Clinical Activity Summary
   ====================================== */

-- Description: Summary of visits, prescriptions, and prescription items
SELECT 'VISITS'            AS TYPE, COUNT(*) AS TOTAL FROM PATIENT_VISITS
UNION ALL
SELECT 'PRESCRIPTIONS',           COUNT(*)        FROM PRESCRIPTIONS
UNION ALL
SELECT 'PRESCRIPTION_ITEMS',      COUNT(*)        FROM PRESCRIPTION_ITEMS;

-- Description: Doctors with their appointment counts
SELECT D.FULL_NAME,
       DEP.DEPARTMENT_NAME,
       COUNT(A.APPOINTMENT_ID) AS TOTAL_APPOINTMENTS
FROM DOCTORS D
JOIN DEPARTMENTS DEP ON D.DEPARTMENT_ID = DEP.DEPARTMENT_ID
LEFT JOIN APPOINTMENTS A ON D.DOCTOR_ID = A.DOCTOR_ID
GROUP BY D.FULL_NAME, DEP.DEPARTMENT_NAME
ORDER BY TOTAL_APPOINTMENTS DESC;

-- Description: Patients with their visit counts
SELECT P.FULL_NAME,
       COUNT(V.VISIT_ID) AS TOTAL_VISITS
FROM PATIENTS P
LEFT JOIN PATIENT_VISITS V ON P.PATIENT_ID = V.PATIENT_ID
GROUP BY P.FULL_NAME
HAVING COUNT(V.VISIT_ID) > 0
ORDER BY TOTAL_VISITS DESC;

/* ======================================
   End of Database Audit
   ====================================== */
