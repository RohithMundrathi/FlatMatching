import { memo } from 'react'
import { cn } from '@/lib/utils'
import { ChevronDown } from 'lucide-react'

interface FilterDropdownOption {
    value: string
    label: string
}

interface FilterDropdownProps {
    value: string
    onChange: (value: string) => void
    options: FilterDropdownOption[]
    placeholder?: string
    className?: string
    id?: string
    'aria-label'?: string
}

/**
 * A reusable dropdown component for filter controls.
 * Used consistently across pages for BHK, furnishing, status filters etc.
 * 
 * @example
 * <FilterDropdown
 *   value={bhkFilter}
 *   onChange={setBhkFilter}
 *   options={bhkOptions}
 *   aria-label="Filter by BHK"
 * />
 */
export const FilterDropdown = memo(function FilterDropdown({
    value,
    onChange,
    options,
    placeholder,
    className,
    id,
    'aria-label': ariaLabel,
}: FilterDropdownProps) {
    return (
        <div className={cn('relative', className)}>
            <select
                id={id}
                value={value}
                onChange={(e) => onChange(e.target.value)}
                className={cn(
                    'appearance-none w-full px-4 py-2.5 pr-10',
                    'bg-white dark:bg-slate-800',
                    'border border-slate-200 dark:border-slate-700',
                    'rounded-lg text-sm font-medium',
                    'text-slate-700 dark:text-slate-200',
                    'focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent',
                    'cursor-pointer transition-colors',
                    'hover:border-slate-300 dark:hover:border-slate-600'
                )}
                aria-label={ariaLabel || placeholder}
            >
                {placeholder && (
                    <option value="" disabled>
                        {placeholder}
                    </option>
                )}
                {options.map((option) => (
                    <option key={option.value} value={option.value}>
                        {option.label}
                    </option>
                ))}
            </select>
            <ChevronDown
                className="absolute right-3 top-1/2 -translate-y-1/2 w-4 h-4 text-slate-400 pointer-events-none"
                aria-hidden="true"
            />
        </div>
    )
})
