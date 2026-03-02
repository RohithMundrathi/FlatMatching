/**
 * Utility to parse Supabase/Postgres errors and return user-friendly messages.
 *
 * Usage:
 *   import { getFriendlyError } from '@/lib/error-utils'
 *   toast.error(getFriendlyError(error, 'Failed to save property'))
 *
 * Or for field-level errors:
 *   const { message, fieldErrors } = parseSupabaseError(error)
 */

// ─── Field-name map: DB column → human label ────────────────────────────────
const FIELD_LABELS: Record<string, string> = {
    flat_no: 'Flat number',
    bhk_type: 'BHK type',
    rent: 'Rent',
    sft: 'Square feet',
    facing: 'Facing direction',
    location: 'Location',
    community_name: 'Community name',
    furnishing_type: 'Furnishing type',
    available_from: 'Available from date',
    Balconies: 'Balconies',
    floor: 'Floor',
    owner_name: 'Owner name',
    phone: 'Phone number',
    agent: 'Agent',
    notes: 'Notes',
    name: 'Name',
    email: 'Email',
    budget_min: 'Minimum budget',
    budget_max: 'Maximum budget',
    move_in_date: 'Move-in date',
    occupation: 'Occupation',
    family_size: 'Family size',
    preferred_locations: 'Preferred locations',
    tenant_type: 'Tenant type',
    preferred_floor: 'Preferred floor',
    status: 'Status',
    agent_id: 'Agent',
    password: 'Password',
    // Check constraints (keeping for safety, though being removed from DB)
}

function fieldLabel(col: string): string {
    return FIELD_LABELS[col] ?? col.replace(/_/g, ' ')
}

// ─── Extract column name from Postgres error detail ──────────────────────────
function extractColumn(detail?: string, message?: string): string | null {
    if (!detail && !message) return null
    const text = `${detail ?? ''} ${message ?? ''}`
    // "Key (flat_no)=..." pattern
    const keyMatch = text.match(/Key \(([^)]+)\)/)
    if (keyMatch) return keyMatch[1]
    // "column \"flat_no\"" pattern
    const colMatch = text.match(/column "([^"]+)"/)
    if (colMatch) return colMatch[1]
    // "null value in column \"flat_no\"" pattern
    const nullMatch = text.match(/null value in column "([^"]+)"/)
    if (nullMatch) return nullMatch[1]
    // "violates check constraint" with column hint
    const checkMatch = text.match(/constraint "([^"]+)"/)
    if (checkMatch) return checkMatch[1]
    return null
}

// ─── Core parser ─────────────────────────────────────────────────────────────
export function parseSupabaseError(error: any): {
    message: string
    fieldErrors?: Record<string, string>
} {
    if (!error) return { message: 'An unexpected error occurred.' }

    const fieldErrors: Record<string, string> = {}
    let message = 'An unexpected error occurred. Please try again.'

    // ── 1. PostgREST / Postgres error codes ──────────────────────────────────
    const code: string | undefined = error?.code
    const detail: string | undefined = error?.details ?? error?.detail
    const hint: string | undefined = error?.hint
    const rawMsg: string | undefined = error?.message

    if (code) {
        switch (code) {
            // Unique violation
            case '23505': {
                const col = extractColumn(detail, rawMsg)
                if (col === 'flat_no') {
                    message = 'A property with this flat number already exists. Please use a different flat number.'
                    fieldErrors['flat_no'] = 'This flat number is already taken.'
                } else if (col === 'email') {
                    message = 'This email address is already registered. Please use a different email.'
                    fieldErrors['email'] = 'Email is already in use.'
                } else if (col === 'phone') {
                    message = 'This phone number is already registered. Please use a different number.'
                    fieldErrors['phone'] = 'Phone number is already in use.'
                } else if (col) {
                    const label = fieldLabel(col)
                    message = `${label} already exists. Please enter a unique value.`
                    fieldErrors[col] = `${label} must be unique.`
                } else {
                    message = 'This record already exists. Please check your entries and try again.'
                }
                break
            }

            // Not-null violation
            case '23502': {
                const col = extractColumn(detail, rawMsg)
                if (col) {
                    const label = fieldLabel(col)
                    message = `"${label}" is required and cannot be left empty.`
                    fieldErrors[col] = `${label} is required.`
                } else {
                    message = 'One or more required fields are missing. Please fill in all required fields.'
                }
                break
            }

            // Foreign key violation
            case '23503': {
                const col = extractColumn(detail, rawMsg)
                if (col === 'agent_id') {
                    message = 'The selected agent no longer exists. Please refresh and try again.'
                } else {
                    message = 'This record is linked to another entry and cannot be changed. Please check related records first.'
                }
                break
            }

            // Check constraint violation
            case '23514': {
                const col = extractColumn(detail, rawMsg)
                if (col === 'tenants_tenant_type_check') {
                    message = 'Please select a valid tenant type. Currently only "Family" or "Bachelors" are accepted.'
                    fieldErrors['tenant_type'] = 'Select a valid type.'
                } else if (col === 'tenants_phone_check' || col === 'flats_phone_check' || col === 'phone') {
                    message = 'Please enter a valid phone number (10-15 digits, e.g., +919000000000).'
                    fieldErrors['phone'] = 'Invalid phone format.'
                } else if (col) {
                    const label = fieldLabel(col)
                    message = `The value entered for "${label}" is not valid. Please check and try again.`
                    fieldErrors[col] = `Invalid value for ${label}.`
                } else {
                    message = 'One of the values entered is not valid according to the system rules. Please review your entries.'
                }
                break
            }

            // String data right truncation (value too long)
            case '22001': {
                const col = extractColumn(detail, rawMsg)
                if (col) {
                    const label = fieldLabel(col)
                    message = `The value for "${label}" is too long. Please shorten it and try again.`
                    fieldErrors[col] = `${label} is too long.`
                } else {
                    message = 'One of the values entered is too long. Please shorten it and try again.'
                }
                break
            }

            // Invalid text representation (e.g. wrong enum value)
            case '22P02': {
                const col = extractColumn(detail, rawMsg)
                if (col) {
                    const label = fieldLabel(col)
                    message = `"${label}" has an invalid value. Please select a valid option.`
                    fieldErrors[col] = `Invalid value for ${label}.`
                } else {
                    message = 'One of the selected options is invalid. Please review your entries.'
                }
                break
            }

            // Numeric value out of range
            case '22003': {
                message = 'One of the numbers entered is out of the allowed range. Please enter a valid amount.'
                break
            }

            // Undefined table
            case '42P01':
                message = 'A system configuration error occurred. Please contact support.'
                break

            // Insufficient privilege
            case '42501':
            case 'PGRST301':
                message = 'You do not have permission to perform this action.'
                break

            // Row-level security violation
            case '42503':
                message = 'Access denied. You are not allowed to modify this record.'
                break

            // JWT / auth errors
            case 'PGRST116':
                message = 'No matching record was found.'
                break

            default:
                // Fall through to message-based detection below
                break
        }
    }

    // ── 2. Supabase Auth errors ───────────────────────────────────────────────
    if (rawMsg && message === 'An unexpected error occurred. Please try again.') {
        const lower = rawMsg.toLowerCase()

        if (lower.includes('invalid login credentials') || lower.includes('invalid email or password')) {
            message = 'Invalid email or password. Please check your credentials and try again.'
        } else if (lower.includes('email not confirmed')) {
            message = 'Please confirm your email address before signing in.'
        } else if (lower.includes('user already registered') || lower.includes('already been registered')) {
            message = 'An account with this email already exists.'
            fieldErrors['email'] = 'Email is already registered.'
        } else if (lower.includes('password should be at least')) {
            message = 'Password is too short. It must be at least 6 characters.'
            fieldErrors['password'] = 'Password must be at least 6 characters.'
        } else if (lower.includes('token has expired') || lower.includes('token is expired')) {
            message = 'Your session has expired. Please sign in again.'
        } else if (lower.includes('network') || lower.includes('fetch')) {
            message = 'Network error. Please check your internet connection and try again.'
        } else if (lower.includes('timeout')) {
            message = 'The request timed out. Please try again.'
        } else if (lower.includes('not found') || lower.includes('no rows')) {
            message = 'The requested record was not found.'
        } else if (lower.includes('permission denied') || lower.includes('not authorized')) {
            message = 'You do not have permission to perform this action.'
        } else if (lower.includes('duplicate') || lower.includes('already exists')) {
            message = 'This record already exists. Please check for duplicates.'
        } else if (lower.includes('violates') && lower.includes('constraint')) {
            message = 'The data entered violates a business rule. Please review your entries.'
        } else if (rawMsg && rawMsg.length < 120) {
            // Only show the raw message if it's short enough to be readable,
            // otherwise fall back to the generic message
            message = rawMsg
        }
    }

    // ── 3. Edge Function / custom structured errors ───────────────────────────
    if (typeof error === 'object' && error.error && error.code) {
        if (error.code === 'VALIDATION_ERROR' && error.details) {
            message = 'Please correct the highlighted errors in the form.'
        } else if (error.code === 'TOKEN_INVALID' || error.code === 'TOKEN_REVOKED') {
            message = 'Your link has expired or is invalid. Please request a new one from your agent.'
        } else if (error.code === 'FORM_TYPE_INVALID') {
            message = 'Invalid form type. Please use the correct link provided by your agent.'
        } else if (typeof error.error === 'string' && error.error.length < 120) {
            message = error.error
        }
    }

    return {
        message,
        fieldErrors: Object.keys(fieldErrors).length > 0 ? fieldErrors : undefined,
    }
}

/**
 * Convenience function: returns just the user-friendly message string.
 * Use this as a drop-in replacement for `error?.message || fallback`.
 *
 * @param error   The caught error object
 * @param fallback  Fallback message shown when no specific message can be determined
 */
export function getFriendlyError(error: any, fallback = 'Something went wrong. Please try again.'): string {
    const { message } = parseSupabaseError(error)
    // If we got back the generic placeholder, use the caller's fallback instead
    if (message === 'An unexpected error occurred. Please try again.') {
        return fallback
    }
    return message
}
