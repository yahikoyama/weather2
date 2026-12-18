CREATE TABLE WeatherLog (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    LogDate DATE,
    CityCode CHAR(4),
    Temperature FLOAT,
    Humidity INT,
    WeatherCode INT,
    TimeSlot CHAR(4),
    CreatedAt DATETIME DEFAULT GETDATE()
);
