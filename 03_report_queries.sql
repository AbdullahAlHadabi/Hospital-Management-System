/* ======================================
   Hospital Management System
   File: 03_report_queries.sql
   Description: Dashboard KPIs, chart data,
                main reports, and validation logic.
   Author:  Database Architect
   Date:    2026-07-16
   Database: Oracle (PL/SQL)
   ====================================== */

SET SERVEROUTPUT ON;

/* ======================================
   Section 1: Dashboard KPIs
   ====================================== */

-- Description: Total number of registered patients
SELECT COUNT(*) AS TOTAL_PATIENTS
FROM PATIENTS;

-- Description: Total number of active doctors
SELECT COUNT(*) AS TOTAL_DOCTORS
FROM DOCTORS
WHERE STATUS = 'Active';

-- Description: Number of medicines with stock below reorder level
SELECT COUNT(*) AS LOW_STOCK
FROM MEDICINES
WHERE CURRENT_STOCK < REORDER_LEVEL;

-- Description: Number of currently admitted patients
SELECT COUNT(*) AS ADMITTED
FROM ADMISSIONS
WHERE STATUS = 'Admitted';

-- Description: Number of today's appointments
SELECT COUNT(*) AS TODAY_APPOINTMENTS
FROM APPOINTMENTS
WHERE TRUNC(APPT_DATE) = TRUNC(SYSDATE);

-- Description: Total number of visits recorded
SELECT COUNT(*) AS TOTAL_VISITS
FROM PATIENT_VISITS;

-- Description: Number of available rooms
SELECT COUNT(*) AS AVAILABLE_ROOMS
FROM ROOMS
WHERE STATUS = 'Available';

-- Description: Total revenue from consultation fees (completed appointments)
SELECT SUM(D.CONSULTATION_FEE) AS TOTAL_REVENUE
FROM APPOINTMENTS A
JOIN DOCTORS D ON A.DOCTOR_ID = D.DOCTOR_ID
JOIN APPOINTMENT_STATUSES S ON A.STATUS_ID = S.STATUS_ID
WHERE S.STATUS_NAME = 'Completed';

/* ======================================
   Section 2: Dashboard Charts
   ====================================== */

-- Description: Appointments per department (Bar Chart)
SELECT D.DEPARTMENT_NAME AS LABEL, COUNT(A.APPOINTMENT_ID) AS VALUE
FROM APPOINTMENTS A
JOIN DOCTORS DOC    ON A.DOCTOR_ID = DOC.DOCTOR_ID
JOIN DEPARTMENTS D  ON DOC.DEPARTMENT_ID = D.DEPARTMENT_ID
GROUP BY D.DEPARTMENT_NAME
ORDER BY VALUE DESC;

-- Description: Patients by gender (Pie Chart)
SELECT GENDER AS LABEL, COUNT(*) AS VALUE
FROM PATIENTS
WHERE GENDER IS NOT NULL
GROUP BY GENDER;

-- Description: Appointment status distribution (Pie Chart)
SELECT S.STATUS_NAME AS LABEL, COUNT(A.APPOINTMENT_ID) AS VALUE
FROM APPOINTMENTS A
JOIN APPOINTMENT_STATUSES S ON A.STATUS_ID = S.STATUS_ID
GROUP BY S.STATUS_NAME;

-- Description: Top 5 most recent appointments (Recent Appointments Widget)
SELECT P.FULL_NAME   AS "Patient",
       A.APPT_DATE   AS "Date",
       S.STATUS_NAME AS "Status"
FROM APPOINTMENTS A
JOIN PATIENTS P           ON A.PATIENT_ID = P.PATIENT_ID
JOIN APPOINTMENT_STATUSES S ON A.STATUS_ID = S.STATUS_ID
WHERE ROWNUM <= 5
ORDER BY A.APPT_DATE DESC;

/* ======================================
   Section 3: Main Reports
   ====================================== */

/* --------------------------------------
   Report 1: Appointments Report
   (Filterable by Department, Doctor,
    Status, and Date Range)
   -------------------------------------- */

-- Description: Full appointments report with filters for department, doctor, status, and date range
SELECT A.APPOINTMENT_ID,
       P.FULL_NAME         AS PATIENT,
       D.FULL_NAME         AS DOCTOR,
       DEP.DEPARTMENT_NAME,
       A.APPT_DATE,
       A.APPT_TIME,
       S.STATUS_NAME,
       A.REASON
FROM APPOINTMENTS A
JOIN PATIENTS P             ON A.PATIENT_ID = P.PATIENT_ID
JOIN DOCTORS D              ON A.DOCTOR_ID  = D.DOCTOR_ID
JOIN DEPARTMENTS DEP        ON D.DEPARTMENT_ID = DEP.DEPARTMENT_ID
JOIN APPOINTMENT_STATUSES S ON A.STATUS_ID  = S.STATUS_ID
WHERE (:P_DEPARTMENT IS NULL OR DEP.DEPARTMENT_ID = :P_DEPARTMENT)
  AND (:P_DOCTOR     IS NULL OR D.DOCTOR_ID      = :P_DOCTOR)
  AND (:P_STATUS     IS NULL OR S.STATUS_ID      = :P_STATUS)
  AND (A.APPT_DATE BETWEEN NVL(:P_DATE_FROM, A.APPT_DATE)
                       AND NVL(:P_DATE_TO,   A.APPT_DATE))
ORDER BY A.APPT_DATE DESC;

/* --------------------------------------
   Report 2: Medicine Stock Report
   (Sorted by stock level ascending,
    flags low-stock items)
   -------------------------------------- */

-- Description: Medicine inventory report with low-stock flag
SELECT MEDICINE_NAME,
       CAT.CATEGORY_NAME,
       CURRENT_STOCK,
       REORDER_LEVEL,
       CASE
           WHEN CURRENT_STOCK < REORDER_LEVEL THEN 'Low Stock'
           ELSE 'Normal'
       END AS STOCK_STATUS
FROM MEDICINES M
JOIN MEDICINE_CATEGORIES CAT ON M.CATEGORY_ID = CAT.CATEGORY_ID
ORDER BY CURRENT_STOCK ASC;

/* --------------------------------------
   Report 3: Patient Visits Report
   (Full visit history with symptoms
    and diagnosis)
   -------------------------------------- */

-- Description: Patient visits history report
SELECT P.FULL_NAME   AS PATIENT,
       D.FULL_NAME   AS DOCTOR,
       V.VISIT_DATE,
       V.SYMPTOMS,
       V.DIAGNOSIS,
       V.FOLLOW_UP_DATE
FROM PATIENT_VISITS V
JOIN PATIENTS P ON V.PATIENT_ID = P.PATIENT_ID
JOIN DOCTORS D  ON V.DOCTOR_ID  = D.DOCTOR_ID
ORDER BY V.VISIT_DATE DESC;

/* --------------------------------------
   Report 4: Admissions Report
   (Room assignment, admission/discharge
    dates, and current status)
   -------------------------------------- */

-- Description: Patient admissions report with room details
SELECT P.FULL_NAME   AS PATIENT,
       D.FULL_NAME   AS DOCTOR,
       R.ROOM_NO,
       R.ROOM_TYPE,
       A.ADMISSION_DATE,
       A.DISCHARGE_DATE,
       A.STATUS
FROM ADMISSIONS A
JOIN PATIENTS P ON A.PATIENT_ID = P.PATIENT_ID
JOIN DOCTORS D  ON A.DOCTOR_ID  = D.DOCTOR_ID
JOIN ROOMS R    ON A.ROOM_ID    = R.ROOM_ID
ORDER BY A.ADMISSION_DATE DESC;

/* ======================================
   Section 4: Validation Logic
   (Used by Oracle APEX page processes
    and item validations)
   ====================================== */

-- Description: Check if a Civil ID already exists (for duplicate patient prevention)
-- APEX item: :CIVIL_ID, :PATIENT_ID
SELECT 1
FROM PATIENTS
WHERE CIVIL_ID = :CIVIL_ID
  AND PATIENT_ID != NVL(:PATIENT_ID, -1);

-- Description: Check if an appointment date is in the past (prevent past-date bookings)
-- APEX item: :APPT_DATE
SELECT 1
FROM DUAL
WHERE :APPT_DATE < TRUNC(SYSDATE);

-- Description: Check if a room is available before assigning an admission
-- APEX item: :ROOM_ID
SELECT 1
FROM ROOMS
WHERE ROOM_ID = :ROOM_ID
  AND STATUS = 'Available';

/* ======================================
   Section 5: Room Status Update Helpers
   (Called during admission/discharge
    processes in APEX)
   ====================================== */

-- Description: Mark room as Occupied when patient is admitted
-- APEX item: :ROOM_ID
UPDATE ROOMS
SET STATUS = 'Occupied'
WHERE ROOM_ID = :ROOM_ID;

-- Description: Mark room as Available when patient is discharged
-- APEX item: :ROOM_ID
UPDATE ROOMS
SET STATUS = 'Available'
WHERE ROOM_ID = :ROOM_ID;

/* ======================================
   End of Report Queries
   ====================================== */
