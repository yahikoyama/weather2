rem PowerShell -ExecutionPolicy RemoteSigned C:\weather\db_sql2csv\exec1.ps1 > C:\weather\db_sql2csv\CSV\city-list.csv
PowerShell -ExecutionPolicy RemoteSigned C:\weather\db_sql2csv\exec1.ps1 > C:\weather\CSV\city-list.csv
start notepad.exe "C:\weather\CSV\city-list.csv"