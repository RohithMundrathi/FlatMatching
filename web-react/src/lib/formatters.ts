/**
 * Utility functions for formatting data consistently across the application.
 */

/**
 * Formats a number as Indian Rupee currency.
 * @param value - The numeric value to format
 * @returns Formatted currency string (e.g., "₹25,000")
 */
export function formatCurrency(value: number): string {
    return new Intl.NumberFormat('en-IN', {
        style: 'currency',
        currency: 'INR',
        maximumFractionDigits: 0,
    }).format(value)
}

/**
 * Formats a date string to a human-readable format.
 * @param date - ISO date string or null
 * @returns Formatted date string (e.g., "Jan 15, 2025") or "N/A"
 */
export function formatDate(date: string | null | undefined): string {
    if (!date) return 'N/A'
    return new Date(date).toLocaleDateString('en-IN', {
        year: 'numeric',
        month: 'short',
        day: 'numeric',
    })
}

/**
 * Formats a date string to a short format.
 * @param date - ISO date string
 * @returns Short date (e.g., "15 Jan")
 */
export function formatShortDate(date: string): string {
    return new Date(date).toLocaleDateString('en-IN', {
        day: 'numeric',
        month: 'short',
    })
}

/**
 * Normalizes phone numbers by removing non-digit characters.
 * @param phone - Raw phone number string
 * @returns Normalized phone number or null
 */
export function normalizePhone(phone: string | null | undefined): string | null {
    if (!phone) return null
    // Remove all non-digit characters except +
    const cleaned = phone.replace(/[^\d+]/g, '')
    return cleaned || null
}

/**
 * Formats a phone number for display.
 * @param phone - Raw phone number
 * @returns Formatted phone (e.g., "+91 98765 43210")
 */
export function formatPhone(phone: string | null | undefined): string {
    if (!phone) return 'N/A'
    const cleaned = phone.replace(/[^\d+]/g, '')
    if (cleaned.length >= 10) {
        // Indian format: +91 XXXXX XXXXX
        const last10 = cleaned.slice(-10)
        const prefix = cleaned.slice(0, -10)
        return `${prefix} ${last10.slice(0, 5)} ${last10.slice(5)}`
    }
    return cleaned
}

/**
 * Gets the appropriate CSS class for a match score.
 * @param score - Match score (0-100)
 * @returns Tailwind CSS class string
 */
export function getScoreColor(score: number): string {
    if (score >= 80) return 'bg-green-100 text-green-800 dark:bg-green-900/30 dark:text-green-400'
    if (score >= 60) return 'bg-yellow-100 text-yellow-800 dark:bg-yellow-900/30 dark:text-yellow-400'
    return 'bg-red-100 text-red-800 dark:bg-red-900/30 dark:text-red-400'
}

/**
 * Gets the color name for a match score.
 * @param score - Match score (0-100)
 * @returns Color name ('green', 'yellow', or 'red')
 */
export function getScoreColorName(score: number): 'green' | 'yellow' | 'red' {
    if (score >= 80) return 'green'
    if (score >= 60) return 'yellow'
    return 'red'
}

/**
 * Truncates text to a maximum length with ellipsis.
 * @param text - Text to truncate
 * @param maxLength - Maximum length before truncation
 * @returns Truncated text with ellipsis if needed
 */
export function truncate(text: string, maxLength: number): string {
    if (text.length <= maxLength) return text
    return text.slice(0, maxLength - 3) + '...'
}

/**
 * Formats square footage with unit.
 * @param sft - Square footage value
 * @returns Formatted string (e.g., "1,200 sft")
 */
export function formatSqft(sft: number): string {
    return `${sft.toLocaleString('en-IN')} sft`
}

/**
 * Formats BHK type for display.
 * @param bhk - BHK number (1-5)
 * @returns Formatted string (e.g., "2 BHK")
 */
export function formatBhk(bhk: number): string {
    return `${bhk} BHK`
}
