# Postman API Guide: Bulk Insertion

To insert multiple records into the **FlatMatching** system using Postman, you should use the direct Supabase (PostgREST) REST endpoints.

## 1. Prerequisites
You will need your Supabase project credentials:
- **Project URL**: `https://<your-project-id>.supabase.co`
- **Anon Key**: Your Supabase `anon` or `service_role` key.

## 2. Shared Request Headers
Apply these headers to all `POST` requests:

| Header | Value | Description |
| :--- | :--- | :--- |
| `Content-Type` | `application/json` | Enforces JSON format |
| `apikey` | `<your-anon-key>` | Authenticates the request |
| `Authorization` | `Bearer <your-anon-key>` | Required for RLS |
| `Prefer` | `  ` | (Optional) Returns the inserted records |

---

## 3. Properties (Flats) Insertion
**Endpoint:** `POST https://<your-project-id>.supabase.co/rest/v1/flats`

### Payload Example (Multiple Records)
To insert multiple properties, send a JSON array in the body:

```json
[
  {
    "agent_id": "YOUR_AGENT_UUID",
    "flat_no": "A-101",
    "community_name": "Skyline Heights",
    "location": "Madhapur",
    "bhk_type": 2,
    "rent": 28000,
    "sft": 1150,
    "facing": "E",
    "furnishing_type": "Semi",
    "owner_name": "Amit Sharma",
    "available": true
  },
  {
    "agent_id": "YOUR_AGENT_UUID",
    "flat_no": "B-205",
    "community_name": "Skyline Heights",
    "location": "Madhapur",
    "bhk_type": 3,
    "rent": 42000,
    "sft": 1600,
    "facing": "W",
    "furnishing_type": "Fully",
    "owner_name": "Suresh Gupta",
    "available": true
  }
]
```

---

## 4. Leads (Tenants) Insertion
**Endpoint:** `POST https://<your-project-id>.supabase.co/rest/v1/tenants`

### Payload Example (Multiple Records)
To insert multiple leads, send a JSON array in the body:

```
prompt:
You are generating JSON payloads for inserting tenant records into a Supabase PostgreSQL database.

STRICT DATA RULES (must be followed exactly):

1. tenant_type
Allowed values only:
- "family"
- "bachelors"
- "any"

Never output:
Family, Bachelors, bachelor, FAMILY, etc.

2. facing
Allowed values only:
- "E"
- "W"
- "N"
- "S"
- null

Never output:
East, West, EN, WE, North-East, etc.
Only a single letter or null.

3. sft_min
Must always be included.

Rules:
- If bhk_type = 2 → sft_min = 1200
- If bhk_type = 3 → sft_min = 1800

Never leave this field null or missing.

4. preferred_floor
Always include:
"preferred_floor": "middle"

5. Output Format
Return ONLY valid JSON array.
No explanations.
No comments.

```

```json
[
  {
    "agent_id": "ad599b34-b97e-4187-8512-c448d0c669d9",
    "name": "Sowmya",
    "phone": "+912222222222",
    "bhk_type": 3,
    "sft_min": 1800,
    "budget_min": 60000,
    "budget_max": 70000,
    "preferred_locations": ["Kondapur", "Gachibowli", "Financial District", "Madhapur"],
    "tenant_type": "bachelors",
    "furnishing_type": "Semi",
    "facing": null,
    "family_size": 3,
    "preferred_floor": "middle"
  },
  {
    "agent_id": "ad599b34-b97e-4187-8512-c448d0c669d9",
    "name": "Avinash Kumar",
    "phone": "+911111111111",
    "bhk_type": 2,
    "sft_min": 1200,
    "budget_min": 45000,
    "budget_max": 50000,
    "preferred_locations": ["Financial District", "Gachibowli", "Narsingi"],
    "tenant_type": "family",
    "furnishing_type": "Semi",
    "facing": null,
    "family_size": null,
    "preferred_floor": "middle"
  }
]
```

> [!TIP]
> **Getting your Agent UUID**: Use the `GET /rest/v1/agents` endpoint or check your profile in the app to find your `id`. This is required for records to be visible in your dashboard.

> [!WARNING]
> Ensure the `agent_id` exists in the `agents` table and you have a valid session if Row Level Security (RLS) is strictly enforced.
