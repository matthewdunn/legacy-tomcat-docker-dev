# JDBC Drivers Directory

Add your database JDBC drivers here:

1. Copy your SQL Server JDBC driver: `mssql-jdbc-X.X.X.jre8.jar`
2. Copy any other database drivers your application needs
3. These will be automatically copied to Tomcat's lib directory

## Example:
```
.docker/lib/
├── mssql-jdbc-8.2.2.jre8.jar
├── oracle-driver.jar (if using Oracle)
└── README.md (this file)
```

The Docker container will automatically copy all `.jar` files from this directory to `/usr/local/tomcat/lib/` during build.