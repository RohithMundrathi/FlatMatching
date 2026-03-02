# Tenant-Property Matching Algorithm Documentation

## Overview
This document explains the enhanced matching algorithm (v2) used to match tenants with properties. The algorithm ensures **only location-matched properties are recommended to clients**.

---

## Core Principle: Location-First Matching

### Primary Requirement: Location Match
**Location matching is a HARD FILTER** - the most critical requirement for recommendations:

- ✅ **IF** tenant has preferred locations → Property **MUST** be in one of those locations
- ✅ **IF** property matches location → Property proceeds to scoring phase (recommendable)
- ❌ **IF** property doesn't match location → Property is **COMPLETELY EXCLUDED** (not recommended)

### Key Guarantee
**All properties in the `match_results` table are location-matched and can be safely recommended to clients.**

---

## Algorithm Flow

### Phase 1: Hard Filters (Deal Breakers)
Properties must pass ALL hard filters to proceed:

1. **Location Filter** ⭐ **PRIMARY**
   - If tenant has `preferred_locations`, flat's `location` must be in that list
   - Properties failing this are skipped entirely

2. **Availability Filter**
   - Property must be marked as `available = true`

3. **Budget Filter**
   - Property rent cannot exceed tenant's `budget_max` by more than 20%
   - Properties exceeding this are excluded

### Phase 2: Scoring System (150 points → normalized to 100)
Only location-matched properties reach this phase. 15 criteria are evaluated:

| Criteria | Points | % Weight | Description |
|----------|--------|----------|-------------|
| **Budget** | 30 | 20.00% | Within budget range (highest priority) |
| **BHK Match** | 20 | 13.33% | Exact BHK match preferred |
| **Location** | 15 | 10.00% | Location preference (already matched) |
| **Community** | 10 | 6.67% | Preferred community/society match |
| **Tenant Type** | 10 | 6.67% | Family/Bachelors compatibility |
| **Furnishing** | 10 | 6.67% | Furnishing type preference |
| **Square Footage** | 10 | 6.67% | Minimum size requirement |
| **Amenities** | 10 | 6.67% | Preferred amenities match |
| **Floor** | 8 | 5.33% | Ground/Middle/Upper preference |
| **Facing** | 8 | 5.33% | Direction preference (N/S/E/W) |
| **Move-in Date** | 8 | 5.33% | Availability timing |
| **Balcony** | 6 | 4.00% | Balcony count preference |
| **Availability** | 5 | 3.33% | Property availability status |
| **Pet Friendly** | 5 | 3.33% | Pet-friendly requirement |
| **Freshness** | 5 | 3.33% | Recently listed preference |
| **TOTAL** | **150** | **100%** | Normalized to 0-100 scale |

### Phase 3: Recommendation Classification
Properties are classified based on final score:

- **🟢 Green** (85-100): Excellent match - proceed with recommendation
- **🟡 Yellow** (70-84): Good match - minor compromises
- **🔴 Red** (50-69): Acceptable - significant compromises
- **⚫ Excluded** (<50): Not stored/recommended

---

## Match Result Structure

Each match result includes:

### Scores Breakdown
```json
{
  "scores": {
    "location": 15,
    "budget": 30,
    "bhk": 20,
    ...
  }
}
```

### Recommendation Data
```json
{
  "recommendation": {
    "location_matched": true,           // Always true if in match_results
    "recommendable": true,              // Can be recommended to client
    "location_requirement_met": true,   // Location preference was satisfied
    "recommendation_reason": "Property is in preferred location: Downtown"
  }
}
```

### Comparison Data
Shows tenant vs property comparison for transparency:
- Budget comparison
- BHK comparison
- Location match confirmation
- Size comparison
- etc.

---

## Usage

### Generate Matches for All Tenants
```sql
SELECT * FROM public.generate_all_matches_v2();
```

Returns:
- Total matches created
- High/Medium/Low match counts
- Tenants processed
- Average score

### Get Matches for Specific Tenant
```sql
SELECT * FROM public.calculate_tenant_flat_matches_v2('tenant-id');
```

### View Detailed Match Insights
```sql
SELECT * FROM vw_tenant_matches_detailed 
WHERE tenant_id = 'tenant-id'
ORDER BY match_score DESC;
```

---

## Algorithm Guarantees

✅ **Location Guarantee**: Only location-matched properties are in `match_results`  
✅ **Recommendation Safety**: All stored matches are safe to recommend  
✅ **Transparency**: Full breakdown shows why property matched  
✅ **Deal Breakers**: Clear identification of compromises/issues  

---

## Example Scenario

### Tenant Requirements:
- **Preferred Locations**: ["Downtown", "Midtown"]
- Budget: ₹20,000 - ₹30,000
- BHK: 2
- Furnishing: Fully Furnished

### Property A: Downtown, ₹25,000, 2 BHK, Fully Furnished
- ✅ Passes Location Filter (Downtown is in preferred list)
- ✅ Passes Budget Filter (within range)
- ✅ Passes Availability Filter
- → **Proceeds to Scoring**: 95/100 → **🟢 GREEN - RECOMMENDED**

### Property B: Uptown, ₹22,000, 2 BHK, Fully Furnished
- ❌ Fails Location Filter (Uptown not in preferred list)
- → **EXCLUDED** - Never reaches scoring phase
- → **NOT RECOMMENDED** to client

---

## Notes

- The algorithm prioritizes **location matching** as the primary requirement
- Properties that don't match location preferences are never shown to clients
- The scoring system refines recommendations among location-matched properties
- All recommendations include detailed breakdown for agent review

---

## Technical Details

- **Function**: `calculate_tenant_flat_matches_v2(uuid)`
- **Algorithm Version**: v2
- **Last Updated**: Enhanced with location-first matching
- **Database**: PostgreSQL (Supabase)
- **RLS**: Row Level Security enforced

