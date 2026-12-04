![version](https://img.shields.io/badge/version-v3.2.4--develop-blue.svg)

## Supported database versions

- Oracle Database 19c with Release Update 19.20 or later, or any newer version (SE/EE/Cloud/Free)

utPLSQL uses SQL macros. Earlier 19c Release Updates are not verified and supported.

We do our best to assure full compatibility with **actively supported** versions of Oracle databases. 
See [this page](https://www.oracle.com/us/support/library/lifetime-support-technology-069183.pdf#page=6) for Oracle Database Releases and their Support Lifetime by Oracle.


### Licensed features required

utPLSQL doesn't require any extra licensed features of Oracle database. It can be installed on any Edition of Oracle Database.

### Storage requirements

utPLSQL will use tablespace for the following:
- storage of annotation cache
- storage of suite cache
- storage of profiler results
- storage for staging utPLSQL reports outputs


utPLSQL purges the staging storage for reports while fetching reports to screen / saving reports to files.

Suite and annotation cache storage requirements are minimal and unless you have hundreds of thousands of tests, you'll probably not even notice the space used. 

Profiler results may require regular purging to assure low space consumption.
utPLSQL does not purge profiler tables as those tables can be shared with other tools.
     

## Downloading utPLSQL

### Manual download

- Go to GitHub releases page for utPLSQL [`https://github.com/utPLSQL/utPLSQL/releases`](https://github.com/utPLSQL/utPLSQL/releases)
- Choose the version to download - latest is always greatest
- Download one of files
    - utPLSQL.tar.gz
    - utPLSQL.zip
    
The files have identical content but use different compression (tar / zip), so choose whichever you prefer for your platform.


### Scripted download

The latest release is always available at `https://github.com/utPLSQL/utPLSQL/releases/latest/download/<file name>`.
The archive extracts into the `utPLSQL` directory.
After downloading, follow the installation instructions in the next sections of this document.

#### Linux and macOS

```bash
curl -LO https://github.com/utPLSQL/utPLSQL/releases/latest/download/utPLSQL.zip
unzip -q utPLSQL.zip
```

To download and extract without keeping the archive:
```bash
curl -L https://github.com/utPLSQL/utPLSQL/releases/latest/download/utPLSQL.tar.gz | tar -xz
```

#### Windows

In PowerShell 5.0 or later, which is included in Windows 10 and Windows Server 2016:
```powershell
Invoke-WebRequest https://github.com/utPLSQL/utPLSQL/releases/latest/download/utPLSQL.zip -OutFile utPLSQL.zip
Expand-Archive utPLSQL.zip -DestinationPath .
```

#### Downloading a specific version

To download a specific version, replace `latest/download` in the URL with `download/<release tag>`, using the tag shown on the [releases page](https://github.com/utPLSQL/utPLSQL/releases).
For example, for version 3.2.2:
```bash
curl -LO https://github.com/utPLSQL/utPLSQL/releases/download/v3.2.2/utPLSQL.zip
```

#### Verifying the download

Each release includes a checksum file next to each archive: `utPLSQL.zip.sha256` and `utPLSQL.tar.gz.sha256`, or `.md5` files for releases before 3.2.3.
On Linux, download the checksum file into the same directory as the archive and check it:
```bash
curl -LO https://github.com/utPLSQL/utPLSQL/releases/latest/download/utPLSQL.zip.sha256
sha256sum -c utPLSQL.zip.sha256
```
In PowerShell, compare the output of `Get-FileHash utPLSQL.zip` with the value in the checksum file.

## Choosing an installation method

utPLSQL is installed into its own database schema. Choose the installation method that matches your access to the database.

| Your situation | Installation method |
|----------------|---------------------|
| You can connect as `SYSDBA` | [Headless installation](#headless-installation) creates the utPLSQL schema, installs utPLSQL and grants it to public in one step. |
| A DBA can run a script or a few statements for you, but you have no DBA privileges yourself, for example on a managed or cloud database | [Installing as the utPLSQL schema owner](#installing-as-the-utplsql-schema-owner) |
| You install with an administrative account step by step | [Manual installation procedure](#manual-installation-procedure) |

The [options for all installation methods](#options-for-all-installation-methods) describe the optional DDL trigger, access for other users, and the privileges of the utPLSQL schema.

## Headless installation

The headless scripts create the utPLSQL schema, install utPLSQL and grant it to public. Run them as `SYSDBA` from the `source` directory.

- `install_headless.sql` installs utPLSQL without the DDL trigger.
- `install_headless_with_trigger.sql` also installs the [DDL trigger](#ddl-trigger).

Both scripts accept three optional parameters:

- username to create as owner of utPLSQL (default `ut3`)
- password for owner of utPLSQL (default `XNtxj8eEgA6X6b6f`)
- tablespace to use for storage of profiler and utPLSQL cache data (default `users`)

Example invocation with default parameters:
```bash
cd source
sqlplus sys/sys_pass@db as sysdba @install_headless.sql
```

Example invocation with parameters and the DDL trigger:
```bash
cd source
sqlplus sys/sys_pass@db as sysdba @install_headless_with_trigger.sql utp3 my_verySecret_password utp3_tablespace
```

## Installing as the utPLSQL schema owner
Use this procedure when you have no DBA privileges, for example on a managed or cloud database where a DBA team or a self-service portal creates database users.
A DBA prepares the utPLSQL schema once. You install and upgrade utPLSQL as the schema owner.

1. Ask a DBA to prepare the utPLSQL schema.
   If the DBA can run scripts, ask them to run `create_utplsql_owner.sql` as `SYSDBA`, see [Creating schema for utPLSQL](#creating-schema-for-utplsql).
   If the schema already exists, for example because you created it in a self-service portal, ask them to run the statements below in SQL*Plus or SQLcl instead.
   These are the statements that `create_utplsql_owner.sql` runs after creating the user.
   Set `ut3_owner_schema` to the name of the utPLSQL schema and `ut3_tablespace` to its tablespace.

    ```sql
    define ut3_owner_schema = ut3
    define ut3_tablespace   = users

    --8<-- "source/create_utplsql_owner.sql:owner_privileges"
    ```

    The `DELEGATE OPTION` lets the utPLSQL schema owner grant the role to utPLSQL packages, but not to other users.
    The context can be created before the package `ut_session_context` exists.

2. Install utPLSQL as the utPLSQL schema owner.

    ```bash
    cd source
    sqlplus ut3/ut3_password@database @install.sql ut3
    ```

3. Give other users access to utPLSQL with grants and synonyms for individual users, see [Allowing other users to access the utPLSQL framework](#allowing-other-users-to-access-the-utplsql-framework).
   Grants and synonyms for public need DBA privileges.
4. Optionally, ask a DBA to install the [DDL trigger](#ddl-trigger).

To upgrade utPLSQL, [purge the utPLSQL schema](#purging-the-utplsql-schema), install the new version as the utPLSQL schema owner and give other users access again.
The role and the context stay in place, so the upgrade needs no DBA, unless the DDL trigger has to be installed again.

To remove utPLSQL completely, ask a DBA to [drop the utPLSQL schema](#dropping-the-utplsql-schema).

## Manual installation procedure

1. [Create the utPLSQL schema](#creating-schema-for-utplsql).
2. [Install utPLSQL](#installing-utplsql).
3. [Allow other users to access utPLSQL](#allowing-other-users-to-access-the-utplsql-framework).
4. Optionally, install the [DDL trigger](#ddl-trigger).

### Creating schema for utPLSQL
To create the utPLSQL schema, grant it the required privileges, and create its role and application context, execute script `create_utplsql_owner.sql` as `SYSDBA` from the `source` directory with parameters:

  - `user name` - the name of the user that will own of utPLSQL object
  - `password`  - the password to be set for that user
  - `tablespace name` - the tablespace name to hold data created during test execution

Example invocation:
```bash
cd source
sqlplus sys/sys_password@database as sysdba @create_utPLSQL_owner.sql ut3 ut3 users  
```

### Installing utPLSQL
To install the utPLSQL framework into your database, go to `source` directory, run the `install.sql` providing the `schema_name` for utPLSQL as parameter.  
Schema must be created prior to calling the `install` script.
You can run the script as the utPLSQL schema owner, see [Installing as the utPLSQL schema owner](#installing-as-the-utplsql-schema-owner), or from an administrative account, for example `SYS` connected as `SYSDBA`.

Example invocation:
```bash
cd source
sqlplus admin/admins_password@database @install.sql ut3  
```

#### Role and application context
The installation uses code based access control (CBAC) to give utPLSQL packages access to internal utPLSQL tables without granting those tables to users.
It grants the role `<utPLSQL schema>_cbac_modify_objects_role` (for example `ut3_cbac_modify_objects_role`) to utPLSQL packages. Each utPLSQL schema gets its own role.

utPLSQL also uses the application context `<utPLSQL schema>_info` (for example `ut3_info`), which makes information about the running test available through [`sys_context`](annotations.md#sys_context).

`create_utplsql_owner.sql` creates the role and the context. When they don't exist yet, `install.sql` creates them, which needs these privileges:

- `CREATE ROLE` for the role.
- `CREATE ANY CONTEXT` for the context. Oracle has no `CREATE CONTEXT` privilege, so `CREATE ANY CONTEXT` is needed even when installing into your own schema.

When the role is already granted to the installing utPLSQL schema owner, `install.sql` uses it.
When the installing user has no `CREATE ANY CONTEXT` privilege, `install.sql` uses the existing context, and stops with an error if the context does not exist or uses a different package.

## Options for all installation methods

### DDL trigger
The DDL trigger is optional. It makes utPLSQL faster to start in schemas with many packages.

utPLSQL finds tests by reading the annotations in package specifications, and keeps them in a cache.
Without the DDL trigger, utPLSQL checks the `last_ddl_time` of the packages in a schema before each test run, and reads the annotations of the changed packages again.
In a schema with a large number of packages, for example an Oracle EBS schema, this check can take a long time.
With the DDL trigger, utPLSQL reads the annotations when a package is compiled, so test runs skip the check.

When the DDL trigger is installed, utPLSQL doesn't look for tests in Oracle-maintained schemas.
You can list these schemas with:
```sql
select username from all_users where oracle_maintained = 'Y';
```

With the [headless installation](#headless-installation), use `install_headless_with_trigger.sql` to install the trigger.
With the other installation methods, run `install_ddl_trigger.sql` from the `source` directory after installing utPLSQL, providing the `schema_name` for utPLSQL as parameter.
You can install the trigger at any time later, and utPLSQL detects it automatically.

Example invocation:
```bash
cd source
sqlplus sys/sys_password@database as sysdba @install_ddl_trigger.sql ut3
```

Install the DDL trigger when connected as `SYSDBA`. The trigger is created in the utPLSQL schema.
The script grants the `ADMINISTER DATABASE TRIGGER` privilege to the utPLSQL schema owner while it creates the trigger, and revokes it afterwards.
A user other than `SYSDBA` therefore needs `ADMINISTER DATABASE TRIGGER` with `ADMIN OPTION`, and `CREATE ANY TRIGGER`.
The utPLSQL schema owner can't install the trigger without that `ADMIN OPTION`, and it loses the `ADMINISTER DATABASE TRIGGER` privilege when the script revokes it.

### Allowing other users to access the utPLSQL framework
In order to allow other users to access utPLSQL, synonyms must be created and privileges granted.
The headless installation grants utPLSQL to public. With the other installation methods, you have two options:

  - use grants and synonyms to public, to allow all users to access the framework
  - use synonyms and grants for individual users to limit the access to the framework
 
To grant utPLSQL to public execute script `source/create_synonyms_and_grants_for_public.sql` and provide `schema_name` where utPLSQL is installed. This needs DBA privileges.

Example invocation:
```bash
cd source
sqlplus admin/admins_password@database @create_synonyms_and_grants_for_public.sql ut3  
```
To grant utPLSQL to an individual user, execute scripts `source/create_user_grants.sql` and `source/create_user_synonyms.sql`, provide `schema_name` where utPLSQL is installed and `user_name` to grant access for.

Example invocation:
```bash
cd source
sqlplus ut3_owner_schema/ut3_password@database @create_user_grants.sql ut3 hr
sqlplus user/user_password@database @create_user_synonyms.sql ut3 hr
```

### Recommended schema
It is highly recommended to install utPLSQL in its own schema. You are free to choose any name for this schema.
Installing utPLSQL into a shared schema is not recommended, as you lose the isolation of the framework.

utPLSQL is using [DBMS_PROFILER tables](https://docs.oracle.com/en/database/oracle/oracle-database/19/arpls/DBMS_PROFILER.html) for code coverage. The tables required by DBMS_PROFILER will be created in the installation schema unless they already exist.

It is up to DBA to maintain the storage of the profiler tables.

### Privileges of the utPLSQL schema owner
The script `create_utplsql_owner.sql` grants the following privileges to the utPLSQL schema owner and creates the role and the application context for it, see [Creating schema for utPLSQL](#creating-schema-for-utplsql).

| Privilege or object | Needed for |
|---------------------|------------|
| `CREATE SESSION`, `CREATE PROCEDURE`, `CREATE TYPE`, `CREATE TABLE`, `CREATE SEQUENCE`, `CREATE VIEW`, `CREATE SYNONYM` | installing utPLSQL |
| `EXECUTE` on `DBMS_LOCK` | synchronizing the test run with the session that reads realtime reports |
| `EXECUTE` on `DBMS_CRYPTO` | installing and running utPLSQL |
| `ALTER SESSION` | running tests |
| quota on the default tablespace | annotation and suite cache, profiler tables, report output |
| role `<utPLSQL schema>_cbac_modify_objects_role`, granted to the owner with `DELEGATE OPTION` | installing and running utPLSQL, see [Role and application context](#role-and-application-context) |
| application context `<utPLSQL schema>_info` | installing and running utPLSQL, see [Role and application context](#role-and-application-context) |

The DDL trigger needs additional privileges, see [DDL trigger](#ddl-trigger).

### Tools for running the installation scripts
The following tools that support the SQL*Plus commands can be used to run the installation scripts:

  - SQL*Plus
  - [SQLcl](https://www.oracle.com/database/sqldeveloper/technologies/sqlcl/)
  - [Oracle SQL Developer](https://www.oracle.com/database/sqldeveloper/)

## Checking environment and utPLSQL version

To check the framework version execute the following query:
```sql linenums="1"
select substr(ut.version(),1,60) as ut_version from dual;
```

Additionally you may retrieve more information about your environment by executing the following query:
```sql linenums="1"
select 
  xmlserialize( content xmltype(ut_run_info()) as clob indent size = 2 )
  from dual;
```

## Additional requirements

In order to use the Code Coverage functionality of utPLSQL, users executing the tests must have the CREATE privilege on the PLSQL code that the coverage is gathered on.
This is a requirement of [DBMS_PROFILER package](https://docs.oracle.com/en/database/oracle/oracle-database/19/arpls/DBMS_PROFILER.html#GUID-DEE5EA97-14AA-4AF2-A5F7-4AB1D004B99F).

In practice, a user running tests for PLSQL code that the user does not own needs to have CREATE ANY PROCEDURE/CREATE ANY TRIGGER privileges.
Running code coverage on objects that the user does not own will **not produce any coverage information** without those privileges.

## Uninstalling utPLSQL

We highly recommend removing utPLSQL by [dropping and recreating the utPLSQL schema](#dropping-the-utplsql-schema), or by [purging the utPLSQL schema](#purging-the-utplsql-schema).
Both work whatever utPLSQL version is installed in the database.

The [uninstall script](#using-the-uninstall-script) is provided as well, but it only works for the utPLSQL version of the sources it comes with, not for the version that is installed in the database.

### Dropping the utPLSQL schema
Run the script `drop_utplsql_owner.sql` as `SYSDBA` from the `source` directory, providing the `schema_name` of utPLSQL as parameter.
The script drops:

- the DDL trigger, if it is installed
- the public and private synonyms pointing to the utPLSQL schema
- the utPLSQL schema with all its objects
- the role `<utPLSQL schema>_cbac_modify_objects_role` and the application context `<utPLSQL schema>_info`

Example invocation:
```bash
cd source
sqlplus sys/sys_password@database as sysdba @drop_utplsql_owner.sql ut3
```

To install utPLSQL again, use the [headless installation](#headless-installation), or [create the utPLSQL schema](#creating-schema-for-utplsql) and install utPLSQL into it.

??? note "Statements run by `drop_utplsql_owner.sql`"
    A DBA who doesn't run scripts can run these statements in SQL*Plus or SQLcl instead.
    Set `ut3_owner_schema` to the name of the utPLSQL schema.

    ```sql
    define ut3_owner_schema = ut3

    --8<-- "source/drop_utplsql_owner.sql:drop_owner"
    ```

### Purging the utPLSQL schema
Purging needs no DBA privileges, so it suits a utPLSQL schema that you [installed as the schema owner](#installing-as-the-utplsql-schema-owner).
Run the script `purge_utplsql_owner.sql` as the utPLSQL schema owner from the `source` directory, providing the `schema_name` of utPLSQL as parameter.
The script drops all objects in the utPLSQL schema, including the [DDL trigger](#ddl-trigger) and any objects of your own, such as custom reporters.
It stops without dropping anything when another user runs it.

Example invocation:
```bash
cd source
sqlplus ut3/ut3_password@database @purge_utplsql_owner.sql ut3
```

What is not purged:

- the utPLSQL schema, the role `<utPLSQL schema>_cbac_modify_objects_role` and the application context `<utPLSQL schema>_info`, so you can install utPLSQL again without a DBA
- the public and private synonyms pointing to the utPLSQL schema

The grants on utPLSQL objects are dropped with the objects.
After you install utPLSQL again, give the grants again, see [Allowing other users to access the utPLSQL framework](#allowing-other-users-to-access-the-utplsql-framework).
If the DDL trigger was installed, ask a DBA to install it again.

??? note "Statements run by `purge_utplsql_owner.sql`"
    Set `ut3_owner_schema` to the name of the utPLSQL schema.

    ```sql
    define ut3_owner_schema = ut3

    --8<-- "source/purge_utplsql_owner.sql:purge_owner"
    ```

### Using the uninstall script
To uninstall run `uninstall.sql` and provide `schema_name` where utPLSQL is installed.

Example invocation:
```bash
cd source
sqlplus admin/admins_password@database @uninstall.sql ut3
```

!!! warning "The uninstall script only works with the exact utPLSQL version."
    For example, the uninstall script of version 3.1.11 doesn't correctly remove version 3.0.0 from your database. 

!!! warning "The uninstall script does not drop the schema."
    It also keeps the application context `<utPLSQL schema>_info`, and keeps the role `<utPLSQL schema>_cbac_modify_objects_role` when the uninstalling user has no privilege to drop it, so utPLSQL can be installed again without a DBA.
    The uninstall script removes all the objects installed by the installation script, and the public and private synonyms pointing to the objects in the utPLSQL schema.
    If you have extended any utPLSQL types such as a custom reporter, these will need to be dropped before the uninstall, otherwise the uninstall script might fail.

## Version upgrade

To upgrade utPLSQL, remove the installed version by [dropping and recreating the utPLSQL schema](#dropping-the-utplsql-schema) or by [purging the utPLSQL schema](#purging-the-utplsql-schema), and install the new version.
Use the scripts from the sources of the new version.
Both ways also remove the grants to other users, so give them again after the installation.

## Working with utPLSQL v2

If you are using utPLSQL v2, you can still install utPLSQL v3.
The only requirement is that utPLSQL v3 needs to be installed in a different schema than utPLSQL v2.

utPLSQL v3 and utPLSQL v2 do not collide on public synonym names. 
