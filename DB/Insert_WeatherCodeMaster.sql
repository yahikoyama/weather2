CREATE TABLE WeatherCodeMaster (
    WeatherCode INT PRIMARY KEY,
    WeatherNameJp NVARCHAR(100),
    WeatherGroup NVARCHAR(50)
);

INSERT INTO WeatherCodeMaster VALUES (200, N'小雨と雷', N'Thunderstorm');
INSERT INTO WeatherCodeMaster VALUES (201, N'雨と雷', N'Thunderstorm');
INSERT INTO WeatherCodeMaster VALUES (202, N'大雨と雷', N'Thunderstorm');

INSERT INTO WeatherCodeMaster VALUES (300, N'弱い霧雨', N'Drizzle');
INSERT INTO WeatherCodeMaster VALUES (301, N'霧雨', N'Drizzle');
INSERT INTO WeatherCodeMaster VALUES (302, N'強い霧雨', N'Drizzle');

INSERT INTO WeatherCodeMaster VALUES (500, N'小雨', N'Rain');
INSERT INTO WeatherCodeMaster VALUES (501, N'雨', N'Rain');
INSERT INTO WeatherCodeMaster VALUES (502, N'強い雨', N'Rain');
INSERT INTO WeatherCodeMaster VALUES (503, N'非常に強い雨', N'Rain');
INSERT INTO WeatherCodeMaster VALUES (504, N'極めて強い雨', N'Rain');

INSERT INTO WeatherCodeMaster VALUES (511, N'氷雨', N'Rain');

INSERT INTO WeatherCodeMaster VALUES (520, N'弱いにわか雨', N'Rain');
INSERT INTO WeatherCodeMaster VALUES (521, N'にわか雨', N'Rain');
INSERT INTO WeatherCodeMaster VALUES (522, N'強いにわか雨', N'Rain');

INSERT INTO WeatherCodeMaster VALUES (600, N'小雪', N'Snow');
INSERT INTO WeatherCodeMaster VALUES (601, N'雪', N'Snow');
INSERT INTO WeatherCodeMaster VALUES (602, N'大雪', N'Snow');

INSERT INTO WeatherCodeMaster VALUES (611, N'みぞれ', N'Snow');
INSERT INTO WeatherCodeMaster VALUES (612, N'にわかみぞれ', N'Snow');

INSERT INTO WeatherCodeMaster VALUES (615, N'小雨と雪', N'Snow');
INSERT INTO WeatherCodeMaster VALUES (616, N'雨と雪', N'Snow');

INSERT INTO WeatherCodeMaster VALUES (620, N'弱いにわか雪', N'Snow');
INSERT INTO WeatherCodeMaster VALUES (621, N'にわか雪', N'Snow');
INSERT INTO WeatherCodeMaster VALUES (622, N'強いにわか雪', N'Snow');

INSERT INTO WeatherCodeMaster VALUES (701, N'霧', N'Atmosphere');
INSERT INTO WeatherCodeMaster VALUES (711, N'煙', N'Atmosphere');
INSERT INTO WeatherCodeMaster VALUES (721, N'もや', N'Atmosphere');
INSERT INTO WeatherCodeMaster VALUES (731, N'砂塵', N'Atmosphere');
INSERT INTO WeatherCodeMaster VALUES (741, N'濃霧', N'Atmosphere');

INSERT INTO WeatherCodeMaster VALUES (800, N'快晴', N'Clear');

INSERT INTO WeatherCodeMaster VALUES (801, N'薄い雲', N'Clouds');
INSERT INTO WeatherCodeMaster VALUES (802, N'雲', N'Clouds');
INSERT INTO WeatherCodeMaster VALUES (803, N'曇りがち', N'Clouds');
INSERT INTO WeatherCodeMaster VALUES (804, N'曇り', N'Clouds');
