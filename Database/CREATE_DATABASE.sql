USE master;
GO

IF EXISTS (SELECT name FROM sys.databases WHERE name = 'Rooms')
    DROP DATABASE Rooms;
GO

CREATE DATABASE Rooms;
GO

USE Rooms;
GO

CREATE TABLE RoomTypes (
    RoomTypeID INT IDENTITY(1,1) PRIMARY KEY,
    TypeName VARCHAR(50) NOT NULL UNIQUE,
    PricePerSqm DECIMAL(10, 2) NOT NULL CHECK (PricePerSqm > 0)
);

CREATE TABLE Rooms (
    RoomID INT IDENTITY(1,1) PRIMARY KEY,
    RoomTypeID INT NOT NULL FOREIGN KEY REFERENCES RoomTypes(RoomTypeID),
    RoomNumber VARCHAR(20) NOT NULL,
    Area DECIMAL(10, 2) NOT NULL CHECK (Area > 0)
);

CREATE TABLE Tenants (
    TenantID INT IDENTITY(1,1) PRIMARY KEY,
    FullName VARCHAR(100) NOT NULL,
    Phone VARCHAR(20) NOT NULL UNIQUE
);

-- договір
CREATE TABLE Pacts (
    PactID INT IDENTITY(1,1) PRIMARY KEY,
    RoomID INT NOT NULL FOREIGN KEY REFERENCES Rooms(RoomID),
    TenantID INT NOT NULL FOREIGN KEY REFERENCES Tenants(TenantID),
    ContractNumber VARCHAR(50) NOT NULL UNIQUE,
    StartDate DATE NOT NULL,
    EndDate DATE NULL -- NULL означає, що договір діє безстроково
);

-- чек
CREATE TABLE Bills (
    BillID INT IDENTITY(1,1) PRIMARY KEY,
    PactID INT NOT NULL FOREIGN KEY REFERENCES Pacts(PactID),
    BillDate DATE NOT NULL,
    Amount DECIMAL(10, 2) NOT NULL CHECK (Amount > 0)
);

-- рахунок
CREATE TABLE Payments (
    PaymentID INT IDENTITY(1,1) PRIMARY KEY,
    PactID INT NOT NULL FOREIGN KEY REFERENCES Pacts(PactID),
    PaymentDate DATE NOT NULL,
    Amount DECIMAL(10, 2) NOT NULL CHECK (Amount > 0)
);
GO

-- Дата завершення (якщо вона є) не може бути раніше дати початку
ALTER TABLE Pacts
ADD CONSTRAINT CK_Pacts_Dates_Valid 
CHECK (EndDate IS NULL OR EndDate >= StartDate);

-- Номер кімнати не може бути порожнім рядком або пробілом
ALTER TABLE Rooms
ADD CONSTRAINT CK_Rooms_Number_NotEmpty 
CHECK (LEN(TRIM(RoomNumber)) > 0);

-- Ім'я не може бути порожнім
ALTER TABLE Tenants
ADD CONSTRAINT CK_Tenants_Name_NotEmpty 
CHECK (LEN(TRIM(FullName)) > 0);

-- Телефон повинен мати хоча б 10 символів (наприклад +380...)
ALTER TABLE Tenants
ADD CONSTRAINT CK_Tenants_Phone_Length 
CHECK (LEN(Phone) >= 10);

-- DW
USE master;
GO

IF EXISTS (SELECT name FROM sys.databases WHERE name = 'RoomsDWH')
    DROP DATABASE RoomsDWH;
GO

CREATE DATABASE RoomsDWH;
GO

USE RoomsDWH;
GO

CREATE TABLE Dim_Date (
    DateKey INT PRIMARY KEY,
    FullDate DATE,
    Year INT,
    Month INT,
    MonthName VARCHAR(20),
    Quarter INT,
    Day INT,
    IsWorkingDay BIT
);

-- Дозволяє об'єднати Bills та Payments в одну таблицю фактів
CREATE TABLE Dim_OperationType (
    OpTypeKey INT IDENTITY(1,1) PRIMARY KEY,
    OperationName VARCHAR(20), -- 'Нарахування' / 'Оплата'
    FinancialSign INT -- 1 (збільшує борг), -1 (зменшує борг)
);

CREATE TABLE Dim_Room (
    RoomKey INT IDENTITY(1,1) PRIMARY KEY,
    RoomID_BK INT, -- Business Key з OLTP
    RoomNumber VARCHAR(20),
    TypeName VARCHAR(50), -- З RoomTypes
    Area DECIMAL(10, 2)
);

CREATE TABLE Dim_Tenant (
    TenantKey INT IDENTITY(1,1) PRIMARY KEY,
    TenantID_BK INT,
    FullName VARCHAR(100),
    Phone VARCHAR(20)
);

CREATE TABLE Dim_Pact (
    PactKey INT IDENTITY(1,1) PRIMARY KEY,
    PactID_BK INT,
    ContractNumber VARCHAR(50),
    StartDate DATE,
    EndDate DATE
);

CREATE TABLE Fact_Finance (
    FinanceFactID BIGINT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT NOT NULL FOREIGN KEY REFERENCES Dim_Date(DateKey),
    TenantKey INT NOT NULL FOREIGN KEY REFERENCES Dim_Tenant(TenantKey),
    PactKey INT NOT NULL FOREIGN KEY REFERENCES Dim_Pact(PactKey),
    OpTypeKey INT NOT NULL FOREIGN KEY REFERENCES Dim_OperationType(OpTypeKey),
    
    Amount DECIMAL(15, 2) NOT NULL DEFAULT 0
);

CREATE TABLE Fact_RoomStatus (
    StatusFactID BIGINT IDENTITY(1,1) PRIMARY KEY,
    DateKey INT NOT NULL FOREIGN KEY REFERENCES Dim_Date(DateKey),
    RoomKey INT NOT NULL FOREIGN KEY REFERENCES Dim_Room(RoomKey),
    
    IsOccupied INT NOT NULL DEFAULT 0, -- 1 = Зайнято, 0 = Вільно (для розрахунку %)
    PotentialRevenue DECIMAL(10, 2) NOT NULL DEFAULT 0 -- Ціна приміщення за цей день
);
GO