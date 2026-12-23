-- Source schema in SQL Server. The default collation is case-insensitive, as in most installations.
IF DB_ID('NycTaxi') IS NULL
    CREATE DATABASE NycTaxi COLLATE SQL_Latin1_General_CP1_CI_AS;
GO
USE NycTaxi;
GO
-- Same columns as samples.nyctaxi.trips, with SQL Server names and types.
CREATE TABLE dbo.Trips (
    TpepPickupDatetime  DATETIME2(0) NOT NULL,
    TpepDropoffDatetime DATETIME2(0) NOT NULL,
    TripDistance        FLOAT        NULL,
    FareAmount          FLOAT        NULL,
    PickupZip           INT          NULL,
    DropoffZip          INT          NULL
);
GO
-- Targets of the procedures.
CREATE TABLE dbo.DailyBoroughSummary (
    TripDate  DATE          NOT NULL,
    Borough   VARCHAR(20)   NOT NULL,
    Trips     INT           NOT NULL,
    TotalFare DECIMAL(12,2) NULL,
    UpdatedAt DATETIME2(0)  NOT NULL,
    CONSTRAINT PK_DailyBoroughSummary PRIMARY KEY (TripDate, Borough)
);
GO
CREATE TABLE dbo.TripAnomaly (
    TripDate           DATE         NOT NULL,
    TpepPickupDatetime DATETIME2(0) NOT NULL,
    PickupZip          INT          NULL,
    Reason             VARCHAR(30)  NOT NULL
);
GO
