-- SMART HOSPITAL MANAGEMENT SYSTEM (SHMS)
-- Combined MySQL Workbench script extracted from the supplied Phase 2, Phase 3 and Phase 4 reports.
-- Phase 1 is a requirements/case-study document and contains no SQL implementation.
-- Phase 3 schema is used as the final schema because it is the normalized implementation
-- and includes the later composite foreign-key integrity rules for Bill.
-- MySQL 8.0.16 or later is required (CHECK constraints and generated columns).
-- WARNING: This script drops and recreates database shms_phase3. Back up any existing data first.


-- ============================================================
-- PART 1: PHASE 3 DATABASE, TABLES AND VIEW
-- ============================================================
DROP DATABASE IF EXISTS shms_phase3;
CREATE DATABASE shms_phase3 CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE shms_phase3;

-- 1. Department
CREATE TABLE Department (
    DepartmentID    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    DepartmentName VARCHAR(80) NOT NULL,
    Location        VARCHAR(100) NULL,
    ContactNo       VARCHAR(15) NULL,
    Status          VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_department PRIMARY KEY (DepartmentID),
    CONSTRAINT uq_department_name UNIQUE (DepartmentName),
    CONSTRAINT chk_department_status CHECK (Status IN ('Active','Inactive'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Patient (Address is composite, stored as separate columns; Age is derived so it is not
-- stored)
CREATE TABLE Patient (
    PatientID          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    PatientName        VARCHAR(100) NOT NULL,
    DOB                DATE         NOT NULL,
    Gender             VARCHAR(10) NOT NULL,
    Phone              VARCHAR(15) NOT NULL,
    Email              VARCHAR(100) NULL,
    HouseBuilding      VARCHAR(100) NULL,
    Street             VARCHAR(100) NULL,
    City               VARCHAR(50) NULL,
    State              VARCHAR(50) NULL,
    Pincode            CHAR(6)      NULL,
    BloodGroup         VARCHAR(3)   NULL,
    EmergencyContact VARCHAR(15) NULL,
    CONSTRAINT pk_patient PRIMARY KEY (PatientID),



    CONSTRAINT chk_patient_gender CHECK (Gender IN ('Male','Female','Other')),
    CONSTRAINT chk_patient_blood CHECK (BloodGroup IS NULL
        OR BloodGroup IN ('A+','A-','B+','B-','AB+','AB-','O+','O-'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. PatientAllergy (multivalued attribute Allergies)
CREATE TABLE PatientAllergy (
    PatientID INT UNSIGNED NOT NULL,
    Allergy    VARCHAR(80) NOT NULL,
    CONSTRAINT pk_patientallergy PRIMARY KEY (PatientID, Allergy),
    CONSTRAINT fk_allergy_patient FOREIGN KEY (PatientID) REFERENCES Patient (PatientID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Doctor
CREATE TABLE Doctor (
    DoctorID            INT UNSIGNED NOT NULL AUTO_INCREMENT,
    DepartmentID        INT UNSIGNED NOT NULL,
    DoctorName          VARCHAR(100) NOT NULL,
    Specialization      VARCHAR(80) NULL,
    Qualification       VARCHAR(100) NULL,
    ExperienceYears     SMALLINT     NOT NULL DEFAULT 0,
    Phone               VARCHAR(15) NOT NULL,
    Email               VARCHAR(100) NULL,
    AvailabilityStatus VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_doctor PRIMARY KEY (DoctorID),
    CONSTRAINT uq_doctor_email UNIQUE (Email),
    CONSTRAINT fk_doctor_department FOREIGN KEY (DepartmentID)
        REFERENCES Department (DepartmentID),
    CONSTRAINT chk_doctor_exp CHECK (ExperienceYears >= 0),
    CONSTRAINT chk_doctor_status CHECK (AvailabilityStatus IN ('Active','OnLeave','Inactive'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Room
CREATE TABLE Room (
    RoomID      INT UNSIGNED NOT NULL AUTO_INCREMENT,
    RoomNumber VARCHAR(10)    NOT NULL,
    RoomType    VARCHAR(30)   NOT NULL,
    Floor       SMALLINT      NULL,
    DailyRate   DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Status      VARCHAR(15)   NOT NULL DEFAULT 'Available',
    CONSTRAINT pk_room PRIMARY KEY (RoomID),
    CONSTRAINT uq_room_number UNIQUE (RoomNumber),
    CONSTRAINT chk_room_rate CHECK (DailyRate >= 0),
    CONSTRAINT chk_room_status CHECK (Status IN ('Available','Occupied','Maintenance'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Bed (weak entity, owner = Room)
CREATE TABLE Bed (
    RoomID     INT UNSIGNED NOT NULL,
    BedNumber SMALLINT UNSIGNED NOT NULL,
    BedStatus VARCHAR(15) NOT NULL DEFAULT 'Available',
    CONSTRAINT pk_bed PRIMARY KEY (RoomID, BedNumber),
    CONSTRAINT fk_bed_room FOREIGN KEY (RoomID) REFERENCES Room (RoomID),
    CONSTRAINT chk_bed_status CHECK (BedStatus IN ('Available','Occupied','Maintenance'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Medication
CREATE TABLE Medication (
    MedicationID    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    MedicationName VARCHAR(100) NOT NULL,
    MedicineType    VARCHAR(30)   NULL,
    Strength        VARCHAR(30)   NULL,
    Manufacturer    VARCHAR(100) NULL,
    UnitPrice       DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Status          VARCHAR(10)   NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_medication PRIMARY KEY (MedicationID),
    CONSTRAINT chk_medication_price CHECK (UnitPrice >= 0),
    CONSTRAINT chk_medication_status CHECK (Status IN ('Active','Inactive'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. LabTest
CREATE TABLE LabTest (
    TestID        INT UNSIGNED NOT NULL AUTO_INCREMENT,
    TestName      VARCHAR(100) NOT NULL,
    TestCategory VARCHAR(50)    NULL,
    SampleType    VARCHAR(30)   NULL,
    TestCost      DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    NormalRange   VARCHAR(100) NULL,
    Status        VARCHAR(10)   NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_labtest PRIMARY KEY (TestID),



    CONSTRAINT chk_labtest_cost CHECK (TestCost >= 0),
    CONSTRAINT chk_labtest_status CHECK (Status IN ('Active','Inactive'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Appointment
-- ActiveFlag is 1 only for Scheduled rows, so the UNIQUE key stops a doctor from having
-- two active appointments at the same date and time (NULLs are ignored by UNIQUE).
CREATE TABLE Appointment (
    AppointmentID    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    PatientID        INT UNSIGNED NOT NULL,
    DoctorID         INT UNSIGNED NOT NULL,
    AppointmentDate DATE          NOT NULL,
    AppointmentTime TIME          NOT NULL,
    Reason           VARCHAR(255) NULL,
    Status           VARCHAR(10) NOT NULL DEFAULT 'Scheduled',
    ActiveFlag       TINYINT GENERATED ALWAYS AS (IF(Status = 'Scheduled', 1, NULL)) STORED,
    CONSTRAINT pk_appointment PRIMARY KEY (AppointmentID),
    CONSTRAINT fk_appt_patient FOREIGN KEY (PatientID) REFERENCES Patient (PatientID),
    CONSTRAINT fk_appt_doctor FOREIGN KEY (DoctorID) REFERENCES Doctor (DoctorID),
    CONSTRAINT uq_appt_patient UNIQUE (AppointmentID, PatientID),
    CONSTRAINT uq_doctor_active_slot
        UNIQUE (DoctorID, AppointmentDate, AppointmentTime, ActiveFlag),
    CONSTRAINT chk_appt_status CHECK (Status IN ('Scheduled','Completed','Cancelled','NoShow'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. Admission (also holds the "allotted" Admission-Bed relationship, since it is 1:N)
-- ActiveBedFlag is 1 while the admission still holds its bed, so one bed cannot be
-- held by two active admissions at once.
CREATE TABLE Admission (
    AdmissionID           INT UNSIGNED NOT NULL AUTO_INCREMENT,
    PatientID             INT UNSIGNED NOT NULL,
    AdmissionDateTime     DATETIME     NOT NULL,
    DischargeDateTime     DATETIME     NULL,
    AdmissionType         VARCHAR(10) NOT NULL,
    DiagnosisAtAdmission VARCHAR(255) NULL,
    Status                VARCHAR(10) NOT NULL DEFAULT 'Planned',
    RoomID                INT UNSIGNED NULL,
    BedNumber             SMALLINT UNSIGNED NULL,
    AllotmentDateTime     DATETIME     NULL,
    ReleaseDateTime       DATETIME     NULL,
    ActiveBedFlag         TINYINT GENERATED ALWAYS AS (
        IF(RoomID IS NOT NULL AND ReleaseDateTime IS NULL
            AND Status IN ('Planned','Admitted'), 1, NULL)
    ) STORED,
    CONSTRAINT pk_admission PRIMARY KEY (AdmissionID),
    CONSTRAINT fk_adm_patient FOREIGN KEY (PatientID) REFERENCES Patient (PatientID),
    CONSTRAINT fk_adm_bed FOREIGN KEY (RoomID, BedNumber) REFERENCES Bed (RoomID, BedNumber),
    CONSTRAINT uq_adm_patient UNIQUE (AdmissionID, PatientID),
    CONSTRAINT uq_active_bed UNIQUE (RoomID, BedNumber, ActiveBedFlag),
    CONSTRAINT chk_adm_type CHECK (AdmissionType IN ('Planned','Emergency')),
    CONSTRAINT chk_adm_status CHECK (Status IN ('Planned','Admitted','Discharged','Cancelled')),
    CONSTRAINT chk_adm_bedpair CHECK ((RoomID IS NULL AND BedNumber IS NULL)
        OR (RoomID IS NOT NULL AND BedNumber IS NOT NULL)),
    CONSTRAINT chk_adm_discharge CHECK (DischargeDateTime IS NULL
        OR DischargeDateTime >= AdmissionDateTime),
    CONSTRAINT chk_adm_release CHECK (ReleaseDateTime IS NULL OR AllotmentDateTime IS NULL
        OR ReleaseDateTime >= AllotmentDateTime)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. Prescription
CREATE TABLE Prescription (
    PrescriptionID    INT UNSIGNED NOT NULL AUTO_INCREMENT,
    PatientID         INT UNSIGNED NOT NULL,
    DoctorID          INT UNSIGNED NOT NULL,
    PrescriptionDate DATE          NOT NULL,
    Diagnosis         VARCHAR(255) NULL,
    Notes             TEXT         NULL,
    Status            VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_prescription PRIMARY KEY (PrescriptionID),
    CONSTRAINT fk_presc_patient FOREIGN KEY (PatientID) REFERENCES Patient (PatientID),
    CONSTRAINT fk_presc_doctor FOREIGN KEY (DoctorID) REFERENCES Doctor (DoctorID),
    CONSTRAINT chk_presc_status CHECK (Status IN ('Active','Completed','Cancelled'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 12. PrescriptionMedication (M:N between Prescription and Medication)
CREATE TABLE PrescriptionMedication (
    PrescriptionID INT UNSIGNED NOT NULL,
    MedicationID    INT UNSIGNED NOT NULL,
    Dosage          VARCHAR(50) NOT NULL,
    Frequency       VARCHAR(50) NOT NULL,
    Duration        VARCHAR(50) NULL,



    Quantity        INT UNSIGNED NOT NULL DEFAULT 1,
    Instructions    VARCHAR(255) NULL,
    CONSTRAINT pk_prescmed PRIMARY KEY (PrescriptionID, MedicationID),
    CONSTRAINT fk_pm_prescription FOREIGN KEY (PrescriptionID)
        REFERENCES Prescription (PrescriptionID),
    CONSTRAINT fk_pm_medication FOREIGN KEY (MedicationID) REFERENCES Medication (MedicationID),
    CONSTRAINT chk_pm_qty CHECK (Quantity > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 13. LabOrder
CREATE TABLE LabOrder (
    LabOrderID INT UNSIGNED NOT NULL AUTO_INCREMENT,
    PatientID   INT UNSIGNED NOT NULL,
    DoctorID    INT UNSIGNED NOT NULL,
    OrderDate   DATE         NOT NULL,
    Priority    VARCHAR(15) NOT NULL DEFAULT 'Routine',
    Status      VARCHAR(12) NOT NULL DEFAULT 'Ordered',
    ReportDate DATE          NULL,
    CONSTRAINT pk_laborder PRIMARY KEY (LabOrderID),
    CONSTRAINT fk_lo_patient FOREIGN KEY (PatientID) REFERENCES Patient (PatientID),
    CONSTRAINT fk_lo_doctor FOREIGN KEY (DoctorID) REFERENCES Doctor (DoctorID),
    CONSTRAINT chk_lo_status CHECK (Status IN ('Ordered','InProgress','Completed','Cancelled')),
    CONSTRAINT chk_lo_report CHECK (ReportDate IS NULL OR ReportDate >= OrderDate)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 14. LabOrderTest (M:N between LabOrder and LabTest)
CREATE TABLE LabOrderTest (
    LabOrderID    INT UNSIGNED NOT NULL,
    TestID        INT UNSIGNED NOT NULL,
    ResultValue   VARCHAR(100) NULL,
    ResultUnit    VARCHAR(30) NULL,
    ResultStatus VARCHAR(30) NULL,
    Remarks       VARCHAR(255) NULL,
    ResultDate    DATE         NULL,
    CONSTRAINT pk_labordertest PRIMARY KEY (LabOrderID, TestID),
    CONSTRAINT fk_lot_order FOREIGN KEY (LabOrderID) REFERENCES LabOrder (LabOrderID),
    CONSTRAINT fk_lot_test FOREIGN KEY (TestID) REFERENCES LabTest (TestID)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 15. Bill (NetAmount is derived, so it is a generated column)
-- Bill keeps its own PatientID (a bill may have no appointment or admission). The two composite
-- foreign keys below force it to be the same patient as the linked appointment / admission.
CREATE TABLE Bill (
    BillID          INT UNSIGNED NOT NULL AUTO_INCREMENT,
    PatientID       INT UNSIGNED NOT NULL,
    AppointmentID INT UNSIGNED NULL,
    AdmissionID     INT UNSIGNED NULL,
    BillDate        DATE          NOT NULL,
    BillType        VARCHAR(30)   NOT NULL,
    Subtotal        DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Discount        DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    Tax             DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    NetAmount       DECIMAL(10,2) GENERATED ALWAYS AS (Subtotal - Discount + Tax) STORED,
    PaidAmount      DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    PaymentMode     VARCHAR(20)   NULL,
    PaymentStatus VARCHAR(15)     NOT NULL DEFAULT 'Pending',
    CONSTRAINT pk_bill PRIMARY KEY (BillID),
    CONSTRAINT uq_bill_appointment UNIQUE (AppointmentID),
    CONSTRAINT fk_bill_patient FOREIGN KEY (PatientID) REFERENCES Patient (PatientID),
    CONSTRAINT fk_bill_appointment FOREIGN KEY (AppointmentID, PatientID)
        REFERENCES Appointment (AppointmentID, PatientID),
    CONSTRAINT fk_bill_admission FOREIGN KEY (AdmissionID, PatientID)
        REFERENCES Admission (AdmissionID, PatientID),
    CONSTRAINT chk_bill_amounts CHECK (Subtotal >= 0 AND Discount >= 0 AND Tax >= 0
        AND PaidAmount >= 0),
    CONSTRAINT chk_bill_discount CHECK (Discount <= Subtotal),
    CONSTRAINT chk_bill_paid CHECK (PaidAmount <= Subtotal - Discount + Tax),
    CONSTRAINT chk_bill_status CHECK (PaymentStatus IN ('Pending','PartiallyPaid','Paid')),
    CONSTRAINT chk_bill_link CHECK (AppointmentID IS NULL OR AdmissionID IS NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Age is derived from DOB, so it is given as a view instead of a column
CREATE VIEW vw_patient_age AS
SELECT PatientID, PatientName, DOB, TIMESTAMPDIFF(YEAR, DOB, CURDATE()) AS Age
FROM Patient;





-- ============================================================
-- PART 2: PHASE 3 SAMPLE DATA
-- ============================================================
USE shms_phase3;

INSERT INTO Department (DepartmentID, DepartmentName, Location, ContactNo, Status) VALUES
(1, 'Cardiology',       'Block A, Floor 2',       '0120-4001101', 'Active'),
(2, 'Orthopaedics',     'Block B, Floor 1',       '0120-4001102', 'Active'),
(3, 'General Medicine', 'Block A, Ground Floor', '0120-4001103', 'Active'),
(4, 'Pathology',        'Block C, Floor 1',       '0120-4001104', 'Active');

INSERT INTO Patient (PatientID, PatientName, DOB, Gender, Phone, Email, HouseBuilding, Street,
                     City, State, Pincode, BloodGroup, EmergencyContact) VALUES
(1, 'Aarav Sharma', '1994-03-12', 'Male', '9876500001', 'aarav.sharma@mail.example', 'H-12',
   'Sector 21', 'Noida', 'Uttar Pradesh', '201301', 'B+', '9876500101'),
(2, 'Meera Nair', '1988-07-25', 'Female', '9876500002', 'meera.nair@mail.example', 'Flat 4B',
   'MG Road', 'Kochi', 'Kerala', '682016', 'O+', '9876500102'),
(3, 'Rohan Gupta', '2001-11-02', 'Male', '9876500003', NULL, '221', 'Karol Bagh',
   'New Delhi', 'Delhi', '110005', 'A+', '9876500103'),
(4, 'Priya Singh', '1975-01-30', 'Female', '9876500004', 'priya.singh@mail.example', 'B-7',
   'Gomti Nagar', 'Lucknow', 'Uttar Pradesh', '226010', 'AB+', '9876500104'),
(5, 'Kabir Malhotra', '1960-09-09', 'Male', '9876500005', 'kabir.m@mail.example', 'H-40',
   'Sector 50', 'Noida', 'Uttar Pradesh', '201301', 'O-', '9876500105'),
(6, 'Ananya Das', '2010-05-18', 'Female', '9876500006', NULL, 'Flat 12, Lake View',
   'Salt Lake', 'Kolkata', 'West Bengal', '700091', 'A-', '9876500106');

INSERT INTO PatientAllergy (PatientID, Allergy) VALUES
(1, 'Penicillin'),
(1, 'Dust'),
(2, 'Peanuts'),
(4, 'Sulfa drugs'),
(5, 'Aspirin');

INSERT INTO Doctor (DoctorID, DepartmentID, DoctorName, Specialization, Qualification,
                    ExperienceYears, Phone, Email, AvailabilityStatus) VALUES
(1, 1, 'Dr. Rakesh Verma', 'Cardiologist', 'MD, DM Cardiology', 14, '9876543101',
   'rakesh.verma@shms.example', 'Active'),
(2, 2, 'Dr. Neha Kapoor', 'Orthopaedic Surgeon', 'MS Orthopaedics', 9, '9876543102',
   'neha.kapoor@shms.example', 'Active'),
(3, 3, 'Dr. Arvind Menon', 'Physician', 'MD Medicine', 11, '9876543103',
   'arvind.menon@shms.example', 'Active'),
(4, 3, 'Dr. Sunita Rao', 'Physician', 'MBBS, DNB', 6, '9876543104',
   'sunita.rao@shms.example', 'OnLeave'),
(5, 4, 'Dr. Imran Sheikh', 'Pathologist', 'MD Pathology', 8, '9876543105',
   'imran.sheikh@shms.example', 'Active');

INSERT INTO Room (RoomID, RoomNumber, RoomType, Floor, DailyRate, Status) VALUES
(1, '101', 'General Ward', 1, 1500.00, 'Available'),
(2, '102', 'Semi-Private', 1, 3000.00, 'Occupied'),
(3, '201', 'Private',       2, 5500.00, 'Available'),
(4, '301', 'ICU',           3, 12000.00, 'Occupied');

INSERT INTO Bed (RoomID, BedNumber, BedStatus) VALUES
(1, 1, 'Available'),
(1, 2, 'Available'),
(2, 1, 'Occupied'),
(2, 2, 'Available'),
(3, 1, 'Available'),
(4, 1, 'Occupied'),
(4, 2, 'Available');

INSERT INTO Medication (MedicationID, MedicationName, MedicineType, Strength, Manufacturer,
                        UnitPrice, Status) VALUES
(1, 'Paracetamol',     'Tablet', '500 mg',     'Sunrise Pharma', 2.50, 'Active'),
(2, 'Amlodipine',      'Tablet', '5 mg',       'Medico Labs',    6.00, 'Active'),
(3, 'Cetirizine',      'Tablet', '10 mg',      'Medico Labs',    3.00, 'Active'),
(4, 'Cholecalciferol', 'Capsule', '60000 IU', 'Healwell',        45.00, 'Active'),
(5, 'Diclofenac',      'Tablet', '50 mg',      'Sunrise Pharma', 4.50, 'Active'),
(6, 'Atorvastatin',    'Tablet', '10 mg',      'Healwell',       8.00, 'Active');

INSERT INTO LabTest (TestID, TestName, TestCategory, SampleType, TestCost, NormalRange, Status) VALUES



(1, 'Complete Blood Count', 'Haematology',    'Blood', 350.00, 'Hb 12-16 g/dL',     'Active'),
(2, 'Lipid Profile', 'Biochemistry', 'Blood', 600.00, 'LDL below 100 mg/dL', 'Active'),
(3, 'Blood Glucose Fasting', 'Biochemistry', 'Blood', 120.00, '70-100 mg/dL',       'Active'),
(4, 'Vitamin D (25-OH)',     'Biochemistry', 'Blood', 1100.00, '30-100 ng/mL',      'Active'),
(5, 'X-Ray Wrist',           'Radiology',     'None', 500.00, NULL,                 'Active');

INSERT INTO Appointment (AppointmentID, PatientID, DoctorID, AppointmentDate, AppointmentTime,
                         Reason, Status) VALUES
(1, 1, 1, '2026-10-06', '10:00:00', 'Chest discomfort',          'Completed'),
(2, 3, 3, '2026-10-07', '11:30:00', 'Fever and cough',           'Completed'),
(3, 2, 3, '2026-10-12', '09:30:00', 'Routine check-up',          'Completed'),
(4, 4, 2, '2026-10-14', '16:00:00', 'Knee pain',                 'Completed'),
(5, 6, 3, '2026-10-21', '10:30:00', 'Skin rash',                 'Cancelled'),
(6, 3, 3, '2026-10-21', '10:30:00', 'Follow-up for fever',       'Scheduled'),
(7, 5, 1, '2026-10-28', '12:00:00', 'Follow-up after discharge', 'Scheduled'),
(8, 1, 2, '2026-10-27', '15:30:00', 'Wrist fracture review',     'Scheduled');

INSERT INTO Admission (AdmissionID, PatientID, AdmissionDateTime, DischargeDateTime, AdmissionType,
                       DiagnosisAtAdmission, Status, RoomID, BedNumber, AllotmentDateTime,
                       ReleaseDateTime) VALUES
(1, 5, '2026-10-05 10:15:00', '2026-10-09 11:00:00', 'Emergency',
   'Chest pain, suspected angina', 'Discharged', 4, 1, '2026-10-05 10:40:00',
   '2026-10-09 11:00:00'),
(2, 4, '2026-10-18 09:00:00', NULL, 'Planned', 'Knee replacement surgery', 'Admitted', 2, 1,
   '2026-10-18 09:30:00', NULL),
(3, 1, '2026-10-20 18:20:00', NULL, 'Emergency', 'Fracture of left wrist', 'Admitted', 4, 1,
   '2026-10-20 18:45:00', NULL),
(4, 2, '2026-10-25 08:30:00', NULL, 'Planned', 'Observation for fever', 'Planned', NULL,
   NULL, NULL, NULL);

INSERT INTO Prescription (PrescriptionID, PatientID, DoctorID, PrescriptionDate, Diagnosis,
                          Notes, Status) VALUES
(1, 1, 1, '2026-10-06', 'Mild hypertension', 'Reduce salt intake, review in 2 weeks',
   'Completed'),
(2, 3, 3, '2026-10-07', 'Viral fever', 'Plenty of fluids', 'Completed'),
(3, 2, 3, '2026-10-12', 'Vitamin D deficiency', NULL, 'Active'),
(4, 4, 2, '2026-10-14', 'Osteoarthritis of knee', 'Physiotherapy advised', 'Active'),
(5, 5, 1, '2026-10-09', 'Stable angina', 'Continue medicines after discharge', 'Active');

INSERT INTO PrescriptionMedication (PrescriptionID, MedicationID, Dosage, Frequency, Duration,
                                    Quantity, Instructions) VALUES
(1, 2, '5 mg',     'Once daily',   '14 days', 14, 'Take in the morning'),
(2, 1, '500 mg',   'Thrice daily', '5 days', 15, 'After food'),
(2, 3, '10 mg',    'Once daily',   '5 days',   5, 'At bedtime'),
(3, 4, '60000 IU', 'Once weekly', '8 weeks', 8, 'After a meal'),
(4, 5, '50 mg',    'Twice daily', '7 days', 14, 'After food'),
(4, 1, '500 mg',   'As needed',    '7 days', 10, 'Only if the pain is severe'),
(5, 2, '5 mg',     'Once daily',   '30 days', 30, NULL),
(5, 6, '10 mg',    'Once daily',   '30 days', 30, 'After dinner');

INSERT INTO LabOrder (LabOrderID, PatientID, DoctorID, OrderDate, Priority, Status, ReportDate) VALUES
(1, 1, 1, '2026-10-06', 'Routine', 'Completed', '2026-10-07'),
(2, 2, 3, '2026-10-12', 'Routine', 'Completed', '2026-10-13'),
(3, 5, 1, '2026-10-05', 'Urgent', 'Completed', '2026-10-05'),
(4, 1, 2, '2026-10-20', 'Urgent', 'InProgress', NULL);

INSERT INTO LabOrderTest (LabOrderID, TestID, ResultValue, ResultUnit, ResultStatus, Remarks,
                          ResultDate) VALUES
(1, 2, '182', 'mg/dL', 'High',    'Diet control advised', '2026-10-07'),
(1, 3, '96',   'mg/dL', 'Normal', NULL,                   '2026-10-07'),
(2, 4, '14',   'ng/mL', 'Low',    'Supplement started',   '2026-10-13'),
(2, 1, '13.1', 'g/dL', 'Normal', NULL,                    '2026-10-13'),
(3, 2, '140', 'mg/dL', 'High',    NULL,                   '2026-10-05'),
(4, 5, NULL,   NULL,    NULL,     NULL,                   NULL);

INSERT INTO Bill (BillID, PatientID, AppointmentID, AdmissionID, BillDate, BillType, Subtotal,
                  Discount, Tax, PaidAmount, PaymentMode, PaymentStatus) VALUES
(1, 1, 1, NULL, '2026-10-06', 'Consultation', 800.00, 0.00, 40.00, 840.00, 'UPI', 'Paid'),
(2, 3, 2, NULL, '2026-10-07', 'Consultation', 500.00, 0.00, 25.00, 525.00, 'Cash', 'Paid'),
(3, 2, 3, NULL, '2026-10-12', 'Consultation', 500.00, 50.00, 22.50, 0.00, NULL, 'Pending'),
(4, 4, 4, NULL, '2026-10-14', 'Consultation', 800.00, 0.00, 40.00, 400.00, 'Card',
   'PartiallyPaid'),
(5, 5, NULL, 1, '2026-10-09', 'Inpatient Final', 52000.00, 2000.00, 2500.00, 52500.00,
   'Card', 'Paid'),
(6, 5, NULL, 1, '2026-10-07', 'Inpatient Interim', 20000.00, 0.00, 0.00, 20000.00, 'Cash',
   'Paid'),
(7, 4, NULL, 2, '2026-10-19', 'Inpatient Interim', 15000.00, 0.00, 750.00, 0.00, NULL,
   'Pending');





-- ============================================================
-- PART 3: PHASE 4 SUPPORTING REPORT/AUDIT TABLES
-- ============================================================
USE shms_phase3;
CREATE TABLE IF NOT EXISTS DueReport (
    ReportID INT UNSIGNED NOT NULL AUTO_INCREMENT, PatientID INT UNSIGNED NOT NULL,
    PatientName VARCHAR(100) NOT NULL, TotalDue DECIMAL(10,2) NOT NULL,
    DueLevel VARCHAR(10) NOT NULL, GeneratedAt DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_duereport PRIMARY KEY (ReportID));

CREATE TABLE IF NOT EXISTS RoomChargeReport (
    ReportID INT UNSIGNED NOT NULL AUTO_INCREMENT, AdmissionID INT UNSIGNED NOT NULL,
    PatientName VARCHAR(100) NOT NULL, RoomNumber VARCHAR(10) NOT NULL,
    DailyRate DECIMAL(10,2) NOT NULL, DaysStayed INT NOT NULL, Charge DECIMAL(12,2) NOT NULL,
    AsOfDateTime DATETIME NOT NULL, CONSTRAINT pk_roomchargereport PRIMARY KEY (ReportID));

CREATE TABLE IF NOT EXISTS BillAudit (
    AuditID INT UNSIGNED NOT NULL AUTO_INCREMENT, BillID INT UNSIGNED NOT NULL,
    OldPaidAmount DECIMAL(10,2) NOT NULL, NewPaidAmount DECIMAL(10,2) NOT NULL,
    OldStatus VARCHAR(15) NOT NULL, NewStatus VARCHAR(15) NOT NULL,
    ChangedBy VARCHAR(100) NOT NULL, ChangedAt DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_billaudit PRIMARY KEY (AuditID));


-- ============================================================
-- PART 4: PHASE 4 STORED PROGRAMS (2 CURSORS, 2 PROCEDURES, 2 FUNCTIONS, 2 TRIGGERS)
-- ============================================================
USE shms_phase3;
DELIMITER $$
CREATE PROCEDURE sp_outstanding_dues_report(OUT p_patients INT, OUT p_total DECIMAL(12,2))
BEGIN
    DECLARE v_done    TINYINT DEFAULT 0;
    DECLARE v_pid     INT UNSIGNED;
    DECLARE v_name    VARCHAR(100);
    DECLARE v_due     DECIMAL(10,2);
    DECLARE v_level   VARCHAR(10);
     DECLARE cur_dues CURSOR FOR
         SELECT PatientID, PatientName
         FROM Patient
         WHERE PatientID IN (SELECT PatientID FROM Bill WHERE PaidAmount < NetAmount)
          ORDER BY PatientID;
     DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
     DECLARE EXIT HANDLER FOR SQLEXCEPTION
     BEGIN
          ROLLBACK;
          SET p_patients = -1;
          SET p_total = -1;
     END;
     SET p_patients = 0;
     SET p_total = 0;
     START TRANSACTION;
     DELETE FROM DueReport;
     OPEN cur_dues;
     read_loop: LOOP
         FETCH cur_dues INTO v_pid, v_name;
         IF v_done = 1 THEN
             LEAVE read_loop;
         END IF;
          SET v_due = fn_patient_due(v_pid);
          IF v_due >= 10000 THEN
               SET v_level = 'High';
          ELSEIF v_due >= 1000 THEN
               SET v_level = 'Medium';
          ELSE
               SET v_level = 'Low';
          END IF;
          INSERT INTO DueReport (PatientID, PatientName, TotalDue, DueLevel)
          VALUES (v_pid, v_name, v_due, v_level);
         SET p_patients = p_patients + 1;
         SET p_total = p_total + v_due;
     END LOOP;
     CLOSE cur_dues;
    COMMIT;
END$$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE sp_room_charge_report(IN p_asof DATETIME, OUT p_processed INT,
                                       OUT p_skipped INT, OUT p_total DECIMAL(12,2))
BEGIN
    DECLARE v_done    TINYINT DEFAULT 0;
    DECLARE v_skip    TINYINT DEFAULT 0;
    DECLARE v_adm     INT UNSIGNED;
    DECLARE v_name    VARCHAR(100);
    DECLARE v_room    VARCHAR(10);
    DECLARE v_rate    DECIMAL(10,2);
    DECLARE v_from    DATETIME;
    DECLARE v_days    INT;
    DECLARE v_charge DECIMAL(12,2);
     DECLARE cur_adm CURSOR FOR
         SELECT a.AdmissionID, p.PatientName, r.RoomNumber, r.DailyRate, a.AllotmentDateTime
         FROM Admission a
         JOIN Patient p ON a.PatientID = p.PatientID
         JOIN Room r    ON a.RoomID = r.RoomID
         WHERE a.Status = 'Admitted'
         ORDER BY a.AdmissionID;
     DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
     DECLARE EXIT HANDLER FOR SQLEXCEPTION
     BEGIN
          ROLLBACK;
          SET p_processed = -1;
          SET p_skipped = -1;
          SET p_total = -1;
     END;
     IF p_asof IS NULL THEN
         SET p_asof = NOW();
     END IF;
     SET p_processed = 0;
     SET p_skipped = 0;
     SET p_total = 0;
     START TRANSACTION;
     DELETE FROM RoomChargeReport;
     OPEN cur_adm;
     read_loop: LOOP
         FETCH cur_adm INTO v_adm, v_name, v_room, v_rate, v_from;
         IF v_done = 1 THEN
             LEAVE read_loop;
         END IF;
          SET v_skip = 0;
          SET v_days = NULL;
          BEGIN
              -- fn_stay_days raises 45000 when the report time is before the allotment time
              DECLARE CONTINUE HANDLER FOR SQLSTATE '45000' SET v_skip = 1;
                  SET v_days = fn_stay_days(v_from, p_asof);
           END;
           IF v_skip = 1 OR v_days IS NULL THEN
                SET p_skipped = p_skipped + 1;
           ELSE
                SET v_charge = v_days * v_rate;
                INSERT INTO RoomChargeReport
                    (AdmissionID, PatientName, RoomNumber, DailyRate, DaysStayed, Charge, AsOfDateTime)
                VALUES (v_adm, v_name, v_room, v_rate, v_days, v_charge, p_asof);
                SET p_processed = p_processed + 1;
                SET p_total = p_total + v_charge;
           END IF;
       END LOOP;
       CLOSE cur_adm;
    COMMIT;
END$$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE sp_book_appointment(
    IN p_patient_id INT UNSIGNED,
    IN p_doctor_id INT UNSIGNED,
    IN p_date        DATE,
    IN p_time        TIME,
    IN p_reason      VARCHAR(255),
    OUT p_appt_id    INT UNSIGNED,
    OUT p_message    VARCHAR(200))
BEGIN
    DECLARE v_msg VARCHAR(255);
     -- 1062: the unique key uq_doctor_active_slot found another scheduled appointment
     DECLARE EXIT HANDLER FOR 1062
     BEGIN
          ROLLBACK;
          SET p_appt_id = NULL;
          SET p_message = 'Booking failed: the doctor already has an appointment at that date and time';
     END;
     -- 1452: foreign key failed, so the patient or doctor does not exist
     DECLARE EXIT HANDLER FOR 1452
     BEGIN
          ROLLBACK;
          SET p_appt_id = NULL;
          SET p_message = 'Booking failed: invalid patient ID or doctor ID';
     END;
     -- anything else, including the error raised by the trigger
     DECLARE EXIT HANDLER FOR SQLEXCEPTION
     BEGIN
          GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
          ROLLBACK;
          SET p_appt_id = NULL;
          SET p_message = CONCAT('Booking failed: ', v_msg);
     END;
     START TRANSACTION;
     INSERT INTO Appointment (PatientID, DoctorID, AppointmentDate, AppointmentTime, Reason, Status)
     VALUES (p_patient_id, p_doctor_id, p_date, p_time, p_reason, 'Scheduled');
     SET p_appt_id = LAST_INSERT_ID();
     COMMIT;
    SET p_message = 'Appointment booked successfully';
END$$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE sp_discharge_patient(
    IN p_admission_id INT UNSIGNED,
    IN p_discharge     DATETIME,
    OUT p_room_charge DECIMAL(10,2),
    OUT p_bill_id      INT UNSIGNED,
    OUT p_message      VARCHAR(200))
BEGIN
    DECLARE v_found   TINYINT DEFAULT 1;
    DECLARE v_status VARCHAR(10);
    DECLARE v_patient INT UNSIGNED;
    DECLARE v_room    INT UNSIGNED;
    DECLARE v_bed     SMALLINT UNSIGNED;
    DECLARE v_allot   DATETIME;
    DECLARE v_rate    DECIMAL(10,2);
    DECLARE v_days    INT;
    DECLARE v_charge DECIMAL(10,2);
    DECLARE v_busy    INT DEFAULT 0;
    DECLARE v_text    VARCHAR(100);
    DECLARE v_msg     VARCHAR(255);
     DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
     DECLARE EXIT HANDLER FOR SQLEXCEPTION
     BEGIN
          GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
          ROLLBACK;
          SET p_room_charge = NULL;
          SET p_bill_id = NULL;
          SET p_message = CONCAT('Discharge failed: ', v_msg);
     END;
     START TRANSACTION;
     SELECT Status, PatientID, RoomID, BedNumber, AllotmentDateTime
     INTO v_status, v_patient, v_room, v_bed, v_allot
     FROM Admission
     WHERE AdmissionID = p_admission_id
     FOR UPDATE;
     IF v_found = 0 THEN
         SET v_text = 'Admission not found';
         SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
     END IF;
     IF v_status <> 'Admitted' THEN
         SET v_text = 'Only an admitted patient can be discharged';
         SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
     END IF;
     IF v_room IS NULL OR v_allot IS NULL THEN
         SET v_text = 'No bed is allotted to this admission';
         SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
     END IF;
     SELECT DailyRate INTO v_rate FROM Room WHERE RoomID = v_room;
     SET v_days = fn_stay_days(v_allot, p_discharge);
     SET v_charge = v_days * v_rate;
     UPDATE Admission
     SET Status = 'Discharged', DischargeDateTime = p_discharge, ReleaseDateTime = p_discharge
     WHERE AdmissionID = p_admission_id;
     UPDATE Bed SET BedStatus = 'Available' WHERE RoomID = v_room AND BedNumber = v_bed;
     SELECT COUNT(*) INTO v_busy FROM Bed WHERE RoomID = v_room AND BedStatus = 'Occupied';
     IF v_busy = 0 THEN
         UPDATE Room SET Status = 'Available' WHERE RoomID = v_room;
     END IF;
     INSERT INTO Bill (PatientID, AdmissionID, BillDate, BillType, Subtotal, Discount, Tax,
                       PaidAmount, PaymentStatus)
     VALUES (v_patient, p_admission_id, DATE(p_discharge), 'Inpatient Final', v_charge, 0.00,
             ROUND(v_charge * 0.05, 2), 0.00, 'Pending');
     SET p_bill_id = LAST_INSERT_ID();
     SET p_room_charge = v_charge;
    COMMIT;
    SET p_message = 'Patient discharged and final bill generated';
END$$
DELIMITER ;

DELIMITER $$
CREATE FUNCTION fn_stay_days(p_from DATETIME, p_to DATETIME)
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE v_text VARCHAR(100);
       -- missing date: nothing can be calculated
       IF p_from IS NULL OR p_to IS NULL THEN
           RETURN NULL;
       END IF;
       -- the end cannot be before the start
       IF p_to < p_from THEN
           SET v_text = 'End date and time cannot be before the start';
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
       END IF;
    -- every started 24 hours counts as one day, and the minimum is one day
    RETURN GREATEST(1, CEIL(TIMESTAMPDIFF(MINUTE, p_from, p_to) / 1440));
END$$
DELIMITER ;

DELIMITER $$
CREATE FUNCTION fn_patient_due(p_patient_id INT UNSIGNED)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_exists INT DEFAULT 0;
    DECLARE v_due DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_text VARCHAR(100);
       SELECT COUNT(*) INTO v_exists FROM Patient WHERE PatientID = p_patient_id;
       IF v_exists = 0 THEN
           SET v_text = 'Patient not found';
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
       END IF;
       SELECT COALESCE(SUM(NetAmount - PaidAmount), 0.00) INTO v_due
       FROM Bill
       WHERE PatientID = p_patient_id;
    RETURN v_due;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER trg_appointment_before_insert
BEFORE INSERT ON Appointment
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10);
    DECLARE v_text   VARCHAR(100);
       SELECT AvailabilityStatus INTO v_status FROM Doctor WHERE DoctorID = NEW.DoctorID;
    -- if the doctor does not exist, v_status stays NULL and the foreign key reports the error
    IF v_status IS NOT NULL AND v_status <> 'Active' THEN
        SET v_text = CONCAT('Doctor is not available for new appointments (status: ', v_status, ')');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER trg_bill_before_update
BEFORE UPDATE ON Bill
FOR EACH ROW
BEGIN
    DECLARE v_net DECIMAL(10,2);
    DECLARE v_text VARCHAR(100);
       IF NEW.PaidAmount < OLD.PaidAmount THEN
           SET v_text = 'Paid amount cannot be reduced';
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
       END IF;
       -- NetAmount is a generated column, so it is calculated again here from the new values
       SET v_net = NEW.Subtotal - NEW.Discount + NEW.Tax;
       IF NEW.PaidAmount > v_net THEN
           SET v_text = 'Paid amount cannot be more than the net amount';
           SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
       END IF;
       IF NEW.PaidAmount = 0 THEN
            SET NEW.PaymentStatus = 'Pending';
       ELSEIF NEW.PaidAmount < v_net THEN
            SET NEW.PaymentStatus = 'PartiallyPaid';
       ELSE
            SET NEW.PaymentStatus = 'Paid';
       END IF;
    IF NEW.PaidAmount <> OLD.PaidAmount OR NEW.PaymentStatus <> OLD.PaymentStatus THEN
        INSERT INTO BillAudit (BillID, OldPaidAmount, NewPaidAmount, OldStatus, NewStatus, ChangedBy)
        VALUES (OLD.BillID, OLD.PaidAmount, NEW.PaidAmount, OLD.PaymentStatus,
                NEW.PaymentStatus, CURRENT_USER());
    END IF;
END$$
DELIMITER ;


-- ============================================================
-- END OF COMBINED SHMS SCRIPT
-- Demo/test statements from Phase 4 are intentionally not auto-run;
-- run the report/demo calls separately after reviewing their effects.
-- ============================================================
