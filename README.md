# Ed-Fi-Model

[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/Ed-Fi-Alliance-OSS/Ed-Fi-Model/badge)](https://securityscorecards.dev/viewer/?uri=github.com/Ed-Fi-Alliance-OSS/Ed-Fi-Model)

This repository contains the MetaEd grammar files for the Ed-Fi Data Standard.

## Overview

Ed-Fi-Model provides the core data definitions for the Ed-Fi Data Standard,
enabling interoperability and data exchange in education technology systems. The
MetaEd grammar files define entities, associations, and extensions used
throughout the Ed-Fi ecosystem.

## Authoring

Install the MetaEd extension in Visual Studio. See
[MetaEd IDE](https://docs.ed-fi.org/reference/metaed) documentation for more
information.

## Command Line Operations

These instructions are only necessary when trying to perform command line
operations, outside of the MetaEd IDE.

### Prerequisites

* [Node.js](https://nodejs.org/) (LTS recommended)

### Installation

Install dependencies using npm:

```shell
npm install
```

Or, to ensure a clean install of the latest dependencies:

```shell
npm ci
```

### Building the Project

You can build the MetaEd grammar files directly from the command line:

```shell
npm start
```

#### Output

The build output is formatted for use in Visual Studio Code and consists of JSON log lines. You may see embedded color codes such as `\u001b[90m`—these can be ignored in plain text output. Each log line includes a `level` property; pay attention to lines with `"level":"error"` as these must be addressed. Warnings about deprecation can generally be ignored in this context.

Example output:

```shell
{"level":"info","message":"- edfiUnified, tech version 7.3.0"}
{"level":"info","message":"- edfiUnifiedAdvanced, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsRelational, tech version 7.3.0"}
{"level":"info","message":"- edfiApiSchema, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsSqlServer, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsPostgresql, tech version 7.3.0"}
{"level":"info","message":"- edfiXsd, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsChangeQuery, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsChangeQuerySqlServer, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsChangeQueryPostgresql, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsRecordOwnership, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsRecordOwnershipSqlServer, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsRecordOwnershipPostgresql, tech version 7.3.0"}
{"level":"info","message":"- edfiOdsApi, tech version 7.3.0"}
{"level":"info","message":"- edfiXmlDictionary, tech version 7.3.0"}
{"level":"info","message":"- edfiSqlDictionary, tech version 7.3.0"}
{"level":"info","message":"- edfiHandbook, tech version 7.3.0"}
{"level":"info","message":"Loading .metaed files"}
{"level":"info","message":"- package (830 .metaed files loaded)"}
{"level":"info","message":"Running plugins"}
{"level":"info","message":"- edfiUnified"}
{"level":"info","message":"- edfiUnifiedAdvanced"}
{"level":"info","message":"- edfiOdsRelational"}
{"level":"info","message":"- edfiApiSchema"}
{"level":"info","message":"- edfiOdsSqlServer"}
{"level":"info","message":"- edfiOdsPostgresql"}
{"level":"info","message":"- edfiXsd"}
{"level":"info","message":"- edfiOdsChangeQuery"}
{"level":"info","message":"- edfiOdsChangeQuerySqlServer"}
{"level":"info","message":"- edfiOdsChangeQueryPostgresql"}
{"level":"info","message":"- edfiOdsRecordOwnership"}
{"level":"info","message":"- edfiOdsRecordOwnershipSqlServer"}
{"level":"info","message":"- edfiOdsRecordOwnershipPostgresql"}
{"level":"info","message":"- edfiOdsApi"}
{"level":"info","message":"- edfiXmlDictionary"}
{"level":"info","message":"- edfiSqlDictionary"}
{"level":"info","message":"- edfiHandbook"}
{"level":"info","message":"Writing output"}
{"level":"info","message":"- Artifact Directory: D:\\ed-fi\\Ed-Fi-Model\\package\\MetaEdOutput"}
(node:68540) [DEP0147] DeprecationWarning: In future versions of Node.js, fs.rmdir(path, { recursive: true }) will be removed. Use fs.rm(path, { recursive: true }) instead
{"level":"warn","message":"  HispanicLatinoEthnicity is deprecated.  \u001b[90mD:\\ed-fi\\Ed-Fi-Model\\package\\Association\\StudentEducationOrganizationAssociation.metaed (33:10)\u001b[39m"}
{"level":"warn","message":"  SchoolChoiceTransfer is deprecated.  \u001b[90mD:\\ed-fi\\Ed-Fi-Model\\package\\Association\\StudentSchoolAssociation.metaed (34:10)\u001b[39m"}
{"level":"warn","message":"  HispanicLatinoEthnicity is deprecated.  \u001b[90mD:\\ed-fi\\Ed-Fi-Model\\package\\DomainEntity\\ApplicantProfile.metaed (30:10)\u001b[39m"}
{"level":"warn","message":"  HispanicLatinoEthnicity is deprecated.  \u001b[90mD:\\ed-fi\\Ed-Fi-Model\\package\\DomainEntity\\Candidate.metaed (39:8)\u001b[39m"}
{"level":"warn","message":"  HispanicLatinoEthnicity is deprecated.  \u001b[90mD:\\ed-fi\\Ed-Fi-Model\\package\\DomainEntity\\RecruitmentEventAttendance.metaed (18:10)\u001b[39m"}
{"level":"warn","message":"  HispanicLatinoEthnicity is deprecated.  \u001b[90mD:\\ed-fi\\Ed-Fi-Model\\package\\DomainEntity\\Staff.metaed (45:10)\u001b[39m"}
{"level":"warn","message":"  Sex is deprecated.  \u001b[90mD:\\ed-fi\\Ed-Fi-Model\\package\\DomainEntity\\Contact.metaed (16:16)\u001b[39m"}
{"level":"info","message":"Done in \u001b[32m6.51s\u001b[39m."}
```

### Checking the Model with ODS/API Code Generation

Every pull request also runs ODS/API code generation on the core model and
compiles the result, so that a model change that would break the ODS/API fails
before merge. The workflow is `.github/workflows/on-pullrequest-codegen.yml`.

The check builds against a pinned Ed-Fi-ODS commit (`ED_FI_ODS_SHA` in the
workflow). Ed-Fi-ODS has hand-written code for some entities, such as
authorization overrides. If a model change renames or removes one of those
entities on purpose, the check fails until Ed-Fi-ODS is updated and
`ED_FI_ODS_SHA` points to a commit with that update.

To run the same check locally you need PowerShell 7 (`pwsh`), the .NET SDK 10
or later, and a clone of
[Ed-Fi-ODS](https://github.com/Ed-Fi-Alliance-OSS/Ed-Fi-ODS) in a folder named
`Ed-Fi-ODS` next to this repository. Then run:

```shell
npm start
pwsh ./eng/Invoke-OdsCodeGenBuild.ps1
```

The script overwrites the Data Standard 6.2.0 artifacts in your Ed-Fi-ODS
clone, so use a clone without local changes there. To undo the changes:

```shell
git -C ../Ed-Fi-ODS checkout -- Application/EdFi.Ods.Standard
```

## Legal Information

Copyright (C) 2026 Ed-Fi Alliance, LLC. All rights reserved.

Licensed under the [Apache License, Version 2.0](./package/LICENSE) (the "License").

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.

See [NOTICES](NOTICES.md) for additional copyright and license notifications.
