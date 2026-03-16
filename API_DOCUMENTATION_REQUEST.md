# ERPNext 15 HR Module — Complete API Documentation Request

## Context

I am building a **Flutter mobile application called "Match HR"** — an advanced Employee Self-Service portal that connects to **ERPNext 15 (Frappe Framework)**. The backend is hosted at `https://volttest.matchprosys.com`.

I need you to provide me with the **complete, correct API documentation** for every endpoint listed below — including:
- **Full URL** (using Frappe REST API conventions)
- **HTTP Method** (GET / POST / PUT / DELETE)
- **Request Headers** (including authentication)
- **Request Body / Query Parameters** (with exact field names and data types)
- **Response Body** (with exact JSON structure and field names)
- **Important Notes** (field restrictions, required permissions, common errors)
- **Example cURL** for each endpoint

---

## Authentication

ERPNext 15 supports two authentication methods. Please document both:

### Method 1: Session Cookie (Username/Password)
```
POST /api/method/login
Body: {"usr": "username", "pwd": "password"}
```
- Returns `set-cookie` header with session cookie
- All subsequent requests must send this cookie

### Method 2: API Key/Secret Token
```
Header: Authorization: token api_key:api_secret
```
- No login call needed, token is sent with every request

### Logout
```
POST /api/method/logout
```

---

## CRITICAL NOTES FOR ERPNext 15

1. **Response format**: `frappe.client.get_list` returns `{"message": [...]}` NOT `{"data": [...]}`. The resource API `/api/resource/` returns `{"data": {...}}`.
2. **Role restrictions**: Some Employee fields (e.g., `cell_phone`, `company_email`) are NOT accessible via `get_list` for roles like `HR User` or custom roles — querying them causes **HTTP 417 ValidationError**.
3. **Attendance query**: Including `leave_type` in Attendance `get_list` fields causes **417 error** for non-admin users. Do NOT include it.
4. **Server data may be in Arabic**: Leave Types on our server are in Arabic (e.g., "السنوية", "المرضية", "الابوة"). They must be fetched dynamically, never hardcoded.
5. **Error responses (417)**: Errors are in `exception` field (with class prefix like `frappe.exceptions.ValidationError: ...`) and/or `_server_messages` field (JSON-encoded array of JSON objects with `message` key).

---

## MODULES AND APIs NEEDED

### 1. EMPLOYEE MODULE

#### 1.1 Get Current Logged-in User Info
```
GET /api/method/frappe.auth.get_logged_user
→ Returns: {"message": "user@email.com"}
```

#### 1.2 Get Employee Profile (List — safe fields only)
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Employee
  fields=["name","employee_name","designation","department","company","image","date_of_joining","status"]
  filters=[]
  limit_page_length=1
```
**NOTE**: Do NOT include `cell_phone`, `company_email` in fields for get_list — they cause 417 for restricted roles.

#### 1.3 Get Employee Full Document (for Profile screen)
```
GET /api/resource/Employee/{employee_id}
→ Returns full employee document with ALL fields (cell_phone, company_email, personal_email, employment_type, reports_to, etc.)
```

**Please document ALL Employee fields available on the full document.**

---

### 2. ATTENDANCE MODULE

#### 2.1 Employee Checkin (Clock In / Clock Out)
```
POST /api/resource/Employee Checkin
Body: {
  "employee": "HR-EMP-00001",
  "log_type": "Checkout",  // or "Checkin"
  "time": "2026-03-16T09:00:00"
}
```
**Please document**: What are the valid `log_type` values? What fields are returned? Does it auto-create Attendance records?

#### 2.2 Get Employee Checkin Logs
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Employee Checkin
  fields=["name","employee","log_type","time","device_id"]
  filters=[["employee","=","HR-EMP-00001"],["time",">=","2026-03-01"]]
  order_by=time desc
  limit_page_length=50
```

#### 2.3 Get Monthly Attendance Records
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Attendance
  fields=["name","status","attendance_date","working_hours","late_entry","early_exit"]
  filters=[["employee","=","HR-EMP-00001"],["attendance_date",">=","2026-03-01"]]
  order_by=attendance_date desc
  limit_page_length=31
```
**NOTE**: Do NOT include `leave_type` in fields — causes 417 for restricted roles.

**Please document**: What are all valid `status` values? (Present, Absent, Half Day, On Leave, Work From Home?) What other fields are available?

#### 2.4 Get Today's Attendance
Same as above but with filter `["attendance_date","=","2026-03-16"]`

#### 2.5 Attendance Summary / Monthly Report
Is there a built-in API method like:
```
POST /api/method/erpnext.hr.doctype.attendance.attendance.get_monthly_attendance
```
If yes, please document it fully. If not, we'll calculate from the list.

---

### 3. LEAVE MANAGEMENT MODULE

#### 3.1 Get Leave Types (Dynamic — server may have Arabic names)
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Leave Type
  fields=["name","max_leaves_allowed","is_carry_forward","is_earned_leave","allow_negative"]
  limit_page_length=50
```

#### 3.2 Get Leave Applications (Employee's leave history)
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Leave Application
  fields=["name","leave_type","from_date","to_date","total_leave_days","status","description","posting_date","leave_approver","leave_approver_name"]
  filters=[["employee","=","HR-EMP-00001"]]
  order_by=posting_date desc
  limit_page_length=30
```
**Please document**: What are all valid `status` values? (Open, Approved, Rejected, Cancelled?)

#### 3.3 Get Leave Allocations (Leave Balance)
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Leave Allocation
  fields=["name","leave_type","total_leaves_allocated","new_leaves_allocated","unused_leaves","from_date","to_date"]
  filters=[["employee","=","HR-EMP-00001"],["docstatus","=",1]]
  limit_page_length=20
```

#### 3.4 Get Leave Balance (Built-in Method — if available)
Is there a Frappe/ERPNext whitelisted method like:
```
POST /api/method/erpnext.hr.doctype.leave_application.leave_application.get_leave_balance_on
Args: {"employee": "HR-EMP-00001", "date": "2026-03-16", "leave_type": "السنوية"}
```
If yes, please document it. This would give accurate remaining balance.

#### 3.5 Apply for Leave (Create Leave Application)
```
POST /api/resource/Leave Application
Body: {
  "employee": "HR-EMP-00001",
  "leave_type": "السنوية",
  "from_date": "2026-03-20",
  "to_date": "2026-03-22",
  "half_day": 0,
  "half_day_date": null,
  "description": "Family vacation",
  "leave_approver": "admin@example.com",
  "status": "Open",
  "follow_via_email": 1
}
```
**Please document**: What fields are required? What fields are optional? What validations does ERPNext run? Does it auto-calculate `total_leave_days`?

#### 3.6 Cancel Leave Application
```
PUT /api/resource/Leave Application/{name}
Body: {"status": "Cancelled"}
```
Or does it require `frappe.client.cancel`? Please clarify the correct method.

#### 3.7 Get Leave Approvers
How to get the leave approver for a given employee? Is it from:
- `Employee.leave_approver` field?
- `Department Approver` doctype?
- A whitelisted method?

---

### 4. EXPENSE CLAIMS MODULE

#### 4.1 Get Expense Claim Types
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Expense Claim Type
  fields=["name","description"]
  limit_page_length=50
```

#### 4.2 Get Expense Claims (Employee's expenses)
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Expense Claim
  fields=["name","posting_date","total_claimed_amount","total_sanctioned_amount","status","approval_status","expense_type","expense_approver"]
  filters=[["employee","=","HR-EMP-00001"]]
  order_by=posting_date desc
  limit_page_length=20
```
**Please document**: What are all valid `status` values? What are all `approval_status` values? (Draft, Unpaid, Paid? / Pending, Approved, Rejected?)

#### 4.3 Get Expense Claim Detail (with line items)
```
GET /api/resource/Expense Claim/{name}
→ Returns full document including "expenses" child table
```
**Please document the full structure of the `expenses` child table.**

#### 4.4 Create Expense Claim (with line items)
```
POST /api/resource/Expense Claim
Body: {
  "employee": "HR-EMP-00001",
  "posting_date": "2026-03-16",
  "expense_approver": "admin@example.com",
  "expenses": [
    {
      "expense_type": "Travel",
      "amount": 500.0,
      "sanctioned_amount": 500.0,
      "description": "Taxi to client site",
      "expense_date": "2026-03-15"
    }
  ]
}
```
**Please document**: Required vs optional fields. Does it accept file attachments? How to attach receipts?

#### 4.5 File Upload / Attachment
```
POST /api/method/upload_file
```
How to upload a receipt image and attach it to an Expense Claim? Please document the full flow.

---

### 5. SALARY / PAYROLL MODULE

#### 5.1 Get Salary Slips
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Salary Slip
  fields=["name","posting_date","net_pay","gross_pay","total_deduction","status","start_date","end_date"]
  filters=[["employee","=","HR-EMP-00001"]]
  order_by=posting_date desc
  limit_page_length=12
```

#### 5.2 Get Salary Slip Detail (with earnings/deductions breakdown)
```
GET /api/resource/Salary Slip/{name}
→ Returns full document including:
  - "earnings" child table (salary_component, amount)
  - "deductions" child table (salary_component, amount)
```
**Please document the full structure of earnings and deductions child tables.**

#### 5.3 Get Salary Structure Assignment
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Salary Structure Assignment
  fields=["name","salary_structure","from_date","base","variable"]
  filters=[["employee","=","HR-EMP-00001"],["docstatus","=",1]]
  order_by=from_date desc
  limit_page_length=1
```

---

### 6. TASK / PROJECT MODULE

#### 6.1 Get My Tasks (assigned to employee)
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Task
  fields=["name","subject","status","priority","exp_end_date","project","description","completed_by","progress","expected_time","actual_time","_assign"]
  filters=[["_assign","like","%HR-EMP-00001%"]]
  order_by=modified desc
  limit_page_length=30
```
**Please document**: What are all valid `status` values? (Open, Working, Pending Review, Overdue, Completed, Cancelled?) What are all valid `priority` values? (Low, Medium, High, Urgent?)

#### 6.2 Update Task Status
```
PUT /api/resource/Task/{task_name}
Body: {"status": "Completed"}
```

#### 6.3 Add Task Comment
```
POST /api/method/frappe.client.add_comment
Body: {
  "reference_doctype": "Task",
  "reference_name": "TASK-00001",
  "content": "Started working on this",
  "comment_type": "Comment"
}
```

#### 6.4 Get Task Comments
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Comment
  fields=["name","content","comment_type","creation","comment_by","comment_email"]
  filters=[["reference_doctype","=","Task"],["reference_name","=","TASK-00001"]]
  order_by=creation desc
```

#### 6.5 Get Projects List
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Project
  fields=["name","project_name","status","percent_complete","expected_start_date","expected_end_date"]
  limit_page_length=20
```

---

### 7. NOTIFICATION MODULE

#### 7.1 Get Notifications
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Notification Log
  fields=["name","subject","email_content","creation","read","type","document_type","document_name"]
  order_by=creation desc
  limit_page_length=20
```

#### 7.2 Mark Notification as Read
```
PUT /api/resource/Notification Log/{name}
Body: {"read": 1}
```
Or is there a method like `frappe.client.set_value`?

#### 7.3 Get Unread Count
Is there a method to get unread notification count without fetching all notifications?

---

### 8. COMPANY / HOLIDAY MODULE

#### 8.1 Get Company Info
```
GET /api/resource/Company/{company_name}
```

#### 8.2 Get Holiday List
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Holiday
  fields=["name","holiday_date","description","weekly_off"]
  filters=[["parent","=","Holiday List Name"]]
  order_by=holiday_date asc
  limit_page_length=100
```

#### 8.3 Get Holiday List Name for Employee
How to determine which Holiday List applies to a given employee? Is it from:
- `Employee.holiday_list` field?
- `Company.default_holiday_list` field?
- A whitelisted method?

---

### 9. EMPLOYEE ADVANCE / LOAN (if applicable)

#### 9.1 Get Employee Advances
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Employee Advance
  fields=["name","posting_date","advance_amount","paid_amount","status","purpose"]
  filters=[["employee","=","HR-EMP-00001"]]
```

#### 9.2 Request Employee Advance
```
POST /api/resource/Employee Advance
Body: { ... }
```
**Please document all fields.**

---

### 10. EMPLOYEE SEPARATION / ONBOARDING (if applicable)

#### 10.1 Get Onboarding Status
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Employee Onboarding
  filters=[["employee","=","HR-EMP-00001"]]
```

---

### 11. SHIFT MANAGEMENT (if available in ERPNext 15)

#### 11.1 Get Shift Assignment
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Shift Assignment
  fields=["name","shift_type","start_date","end_date","status"]
  filters=[["employee","=","HR-EMP-00001"]]
```

#### 11.2 Get Shift Type Details
```
GET /api/resource/Shift Type/{shift_name}
→ Returns start_time, end_time, etc.
```

---

### 12. TRAINING MODULE (if available)

#### 12.1 Get Training Events
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Training Event
  fields=["name","event_name","type","start_time","end_time","status"]
```

#### 12.2 Get My Training Results
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Training Result
  filters=[["employee","=","HR-EMP-00001"]]
```

---

### 13. DOCUMENT WORKFLOW / APPROVAL

#### 13.1 Approve/Reject Document (for approvers)
How to approve or reject:
- Leave Application
- Expense Claim

Is it via:
```
PUT /api/resource/Leave Application/{name}
Body: {"status": "Approved", "leave_approver": "admin@example.com"}
```
Or via `frappe.client.submit` / `frappe.client.amend`?

#### 13.2 Submit Document (change docstatus)
```
POST /api/method/frappe.client.submit
Body: {"doctype": "Leave Application", "name": "LA-00001"}
```

#### 13.3 Cancel Document
```
POST /api/method/frappe.client.cancel
Body: {"doctype": "Leave Application", "name": "LA-00001"}
```

---

### 14. DASHBOARD / ANALYTICS APIs

#### 14.1 Attendance Report Method
Is there a whitelisted method like:
```
POST /api/method/erpnext.hr.report.monthly_attendance_sheet.monthly_attendance_sheet.execute
```

#### 14.2 Employee Count / Department Stats
Any method to get headcount by department, designation, etc.?

#### 14.3 Leave Ledger
```
GET /api/method/frappe.client.get_list
Params:
  doctype=Leave Ledger Entry
  fields=["name","employee","leave_type","leaves","from_date","to_date","transaction_type","transaction_name"]
  filters=[["employee","=","HR-EMP-00001"]]
  order_by=from_date desc
```

---

### 15. UTILITY / GENERIC APIs

#### 15.1 Get Document Count
```
POST /api/method/frappe.client.get_count
Body: {"doctype": "Leave Application", "filters": {"employee": "HR-EMP-00001", "status": "Open"}}
```

#### 15.2 Get Value
```
POST /api/method/frappe.client.get_value
Body: {"doctype": "Employee", "fieldname": "leave_approver", "filters": {"name": "HR-EMP-00001"}}
```

#### 15.3 Set Value
```
POST /api/method/frappe.client.set_value
Body: {"doctype": "Notification Log", "name": "...", "fieldname": "read", "value": 1}
```

#### 15.4 File Upload
```
POST /api/method/upload_file
Content-Type: multipart/form-data
Fields: file, doctype, docname, is_private
```

#### 15.5 Get Report
```
POST /api/method/frappe.client.get_report
Body: {"report_name": "Monthly Attendance Sheet", "filters": {"month": "March", "year": "2026"}}
```

---

## ADDITIONAL FEATURES I WANT TO IMPLEMENT

Please also document APIs needed for these advanced features:

### A. Employee Directory
- Search employees by name/department
- View org chart (reports_to hierarchy)

### B. Announcements / Company News
- Is there a "Circular" or "Announcement" doctype?
- Or do we use `Notification Log` for company-wide announcements?

### C. Employee Grievance
```
doctype=Employee Grievance
```

### D. Overtime Entry
```
doctype=Overtime Entry (if exists in ERPNext 15)
```

### E. Compensatory Leave Request
```
doctype=Compensatory Leave Request
```

### F. Leave Encashment
```
doctype=Leave Encashment
```

### G. Employee Benefit Application / Claim
```
doctype=Employee Benefit Application
doctype=Employee Benefit Claim
```

### H. Travel Request
```
doctype=Travel Request (if exists)
```

### I. Vehicle Log
```
doctype=Vehicle Log
```

### J. Employee Skill Map
```
doctype=Employee Skill Map
```

---

## OUTPUT FORMAT REQUESTED

For each API endpoint, please provide:

```
### [Feature Name]

**Endpoint**: `METHOD /api/...`

**Headers**:
```json
{
  "Content-Type": "application/json",
  "Cookie": "sid=xxx" // OR "Authorization": "token key:secret"
}
```

**Request Parameters / Body**:
```json
{ ... }
```

**Response (Success)**:
```json
{ ... }
```

**Response (Error)**:
```json
{ ... }
```

**Required Fields**: [list]
**Optional Fields**: [list]
**Valid Values**: status: [Open, Approved, ...], priority: [Low, Medium, ...]
**Permissions Required**: [role]
**Common Errors**: [list of gotchas]

**cURL Example**:
```bash
curl -X POST ...
```
```

---

## SERVER INFO
- **ERPNext Version**: 15 (latest)
- **Frappe Framework**: 15
- **Base URL**: `https://volttest.matchprosys.com`
- **Test User**: hr_agent (has HR User or Employee Self-Service role)
- **Known Restricted Fields for this role**: `cell_phone`, `company_email` in Employee get_list

Please be thorough and accurate. This documentation will be used to build a production mobile app. Every field name, endpoint, and response structure must be exactly correct for ERPNext 15.
