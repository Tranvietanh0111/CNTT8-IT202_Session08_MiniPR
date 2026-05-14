CREATE DATABASE hospita;
USE hospita;
CREATE TABLE patients (
    patient_id varchar(10) primary key,
    patient_name varchar(100) not null,
    patient_dob date not null,
    patient_phone varchar(15) not null unique,
    patient_address varchar(255)
);

CREATE TABLE doctors (
    doctor_id varchar(10) primary key,
    doctor_name varchar(100) not null,
    doctor_specialty varchar(100) not null,
    doctor_experience int check (doctor_experience >= 0),
    doctor_status tinyint default 1
);

CREATE TABLE appointments (
    app_id varchar(10) primary key,
    patient_id varchar(10) not null,
    doctor_id varchar(10) not null,
    app_date date not null,
    app_cost decimal(12,2) check (app_cost >= 0),
    app_status varchar(20) check (app_status in ('Pending','Completed','Cancelled')),
    foreign key (patient_id) references patients(patient_id),
    foreign key (doctor_id) references doctors(doctor_id)
);
CREATE TABLE prescriptions (
    pres_id int primary key auto_increment,
    app_id varchar(10) unique,
    pres_medicine_details text,
    pres_total_meds_cost decimal(12,2) check (pres_total_meds_cost >= 0),
    foreign key (app_id) references appointments(app_id)
);
INSERT INTO patients VALUES
('BN001','Nguyen Thi Ha','2000-05-15','0901111222','Ha Noi'),
('BN002','Tran Thu Binh','1998-08-20','0912222333','Hai Phong'),
('BN003','Le Van Chien','1999-07-26','0983333444','Ha Noi'),
('BN004','Nguyen Xuan Bach','1998-03-31','0964444555','Da Nang'),
('BN005','Tran Minh Cuong','1995-02-19','0975555666','Ha Noi');

INSERT INTO doctors VALUES
('BS001','Nguyen Lan Viet','cardiology',18,1),
('BS002','Tran Ngoc Luong','surgery',15,1),
('BS003','Nguyen Chan Hung','oncology',16,0),
('BS004','Nguyen Van Lieu','neurology',13,1),
('BS005','Nguyen Viet Tien','gynecology',12,1);

INSERT INTO appointments VALUES
('PK001','BN001','BS001','2026-05-13',500000,'Completed'),
('PK002','BN002','BS002','2026-04-16',300000,'Completed'),
('PK003','BN001','BS003','2026-03-29',700000,'Completed'),
('PK004','BN003','BS001','2026-05-13',400000,'Pending'),
('PK005','BN004','BS004','2026-04-12',200000,'Cancelled'),
('PK006','BN002','BS002','2026-05-08',300000,'Completed');
INSERT INTO prescriptions (app_id, pres_medicine_details, pres_total_meds_cost) VALUES
('PK001','Aspirin, Beta-blocker',1500000),
('PK002','Vitamin C, Paracetamol',130000),
('PK003','Neurobion, Ginkgo Biloba',3500000);


-- cập nhật tăng 50k cho bác sĩ chuyên khoa tim mạch
UPDATE appointments a
JOIN doctors d ON a.doctor_id = d.doctor_id
SET a.app_cost = a.app_cost + 50000
WHERE d.doctor_specialty = 'cardiology';


-- xóa bác sĩ (phải xóa dữ liệu liên quan trước)
DELETE FROM appointments WHERE doctor_id = 'BS001';
DELETE FROM doctors WHERE doctor_id = 'BS001';


-- lấy danh sách phiếu khám đã hoàn thành
SELECT app_id, doctor_id, app_date, app_cost
FROM appointments
WHERE app_status = 'Completed'
ORDER BY app_date DESC;

-- tìm bệnh nhân ở hà nội có số điện thoại bắt đầu 090
SELECT patient_id, patient_phone, patient_name
FROM patients
WHERE patient_address = 'Ha Noi'
AND patient_phone LIKE '090%';

-- phân trang: lấy 3 bệnh nhân tiếp theo bỏ 2 người đầu
SELECT patient_id, patient_name, patient_dob
FROM patients
LIMIT 3 OFFSET 2;

-- tính hóa đơn 
SELECT 
    p.patient_id,
    p.patient_name,
    d.doctor_name,
    (a.app_cost + IFNULL(pr.pres_total_meds_cost,0)) AS total_payment
FROM appointments a
JOIN patients p ON a.patient_id = p.patient_id
JOIN doctors d ON a.doctor_id = d.doctor_id
LEFT JOIN prescriptions pr ON a.app_id = pr.app_id;

-- thống kê kpi bác sĩ (ít nhất 2 lượt khám)
SELECT 
    d.doctor_id,
    d.doctor_name,
    COUNT(a.app_id) AS total_visits,
    SUM(a.app_cost + IFNULL(pr.pres_total_meds_cost,0)) AS total_revenue
FROM doctors d
JOIN appointments a ON d.doctor_id = a.doctor_id
LEFT JOIN prescriptions pr ON a.app_id = pr.app_id
GROUP BY d.doctor_id, d.doctor_name
HAVING COUNT(a.app_id) >= 2;

-- tìm phiếu khám đã hoàn thành nhưng chưa có đơn thuốc
SELECT a.app_id, a.patient_id, a.app_date
FROM appointments a
LEFT JOIN prescriptions pr ON a.app_id = pr.app_id
WHERE a.app_status = 'Completed'
AND pr.app_id IS NULL;

-- bác sĩ có kinh nghiệm lớn hơn trung bình
SELECT doctor_id, doctor_name, doctor_experience
FROM doctors
WHERE doctor_experience > (
    SELECT AVG(doctor_experience) FROM doctors
);

-- bệnh nhân có phiếu khám đang chờ
SELECT DISTINCT p.patient_id, p.patient_name, p.patient_phone
FROM patients p
JOIN appointments a ON p.patient_id = a.patient_id
WHERE a.app_status = 'Pending';

-- phiếu khám có chi phí cao nhất
SELECT 
    p.patient_name,
    d.doctor_name,
    a.app_date,
    a.app_cost
FROM appointments a
JOIN patients p ON a.patient_id = p.patient_id
JOIN doctors d ON a.doctor_id = d.doctor_id
ORDER BY a.app_cost DESC
LIMIT 1;

-- tìm bệnh nhân vip (chi tiêu nhiều nhất)
SELECT 
    p.patient_id,
    p.patient_name,
    p.patient_phone,
    p.patient_address,
    SUM(a.app_cost + IFNULL(pr.pres_total_meds_cost,0)) AS total_spent
FROM patients p
JOIN appointments a ON p.patient_id = a.patient_id
LEFT JOIN prescriptions pr ON a.app_id = pr.app_id
GROUP BY p.patient_id
HAVING total_spent = (
    SELECT MAX(total)
    FROM (
        SELECT SUM(a.app_cost + IFNULL(pr.pres_total_meds_cost,0)) AS total
        FROM patients p
        JOIN appointments a ON p.patient_id = a.patient_id
        LEFT JOIN prescriptions pr ON a.app_id = pr.app_id
        GROUP BY p.patient_id
    ) t
);