# Subscription API Fix

## Issue
The user reported that the subscriptions API call was returning an empty object/array.
URL: `.../rest/v1/subscriptions?...&status=eq.active`

## Root Cause
The query was explicitly filtering for `status='active'`.
If no agents had an *active* subscription (e.g., all were expired, cancelled, or never subscribed), the API would return an empty list `[]`.
This caused the UI to show no subscription data for any agent, even if they had past subscriptions.

## Solution
Modified the query in `AgentsPage.tsx` to:
1. **Remove** the `.eq('status', 'active')` filter.
2. **Add** `.order('created_at', { ascending: false })` sorting.

## Code Change
```typescript
// Before
.select(...)
.eq('status', 'active')

// After
.select(...)
.order('created_at', { ascending: false })
```

## Benefits
1. **Complete Visibility**: Admins can now see subscription history (Active, Expired, Cancelled).
2. **Latest Status**: Sorting by `created_at desc` ensures we pick the most recent subscription for each agent when merging data.
3. **Debug Friendly**: Easier to see if an agent has *any* subscription record vs. truly none.

## Usage
No action needed. The Agents page will automatically fetch and display the latest subscription status for all agents.
If an agent has an expired subscription, it will now show "Expired" badge instead of nothing.
