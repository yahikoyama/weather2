INSERT INTO ComfortLevel
(
    LevelName,
    MinDI,
    MaxDI
)
SELECT
    N'極寒',
    -100.00,
    -0.01
WHERE NOT EXISTS (
    SELECT 1
    FROM ComfortLevel
    WHERE LevelName = N'極寒'
);