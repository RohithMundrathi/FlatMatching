import { memo } from 'react'
import { cn } from '@/lib/utils'
import { getScoreColor } from '@/lib/formatters'

interface ScoreBadgeProps {
    score: number
    size?: 'sm' | 'md' | 'lg'
    showLabel?: boolean
    className?: string
}

/**
 * A reusable badge component for displaying match scores.
 * Automatically applies color based on score threshold.
 * 
 * @example
 * <ScoreBadge score={85} /> // Shows "85%" in green
 * <ScoreBadge score={65} showLabel /> // Shows "65% Match" in yellow
 */
export const ScoreBadge = memo(function ScoreBadge({
    score,
    size = 'md',
    showLabel = false,
    className,
}: ScoreBadgeProps) {
    const sizeClasses = {
        sm: 'px-2 py-0.5 text-xs',
        md: 'px-2.5 py-1 text-sm',
        lg: 'px-3 py-1.5 text-base',
    }

    return (
        <span
            className={cn(
                'inline-flex items-center font-medium rounded-full',
                sizeClasses[size],
                getScoreColor(score),
                className
            )}
            aria-label={`Match score: ${Math.round(score)} percent`}
        >
            {Math.round(score)}%{showLabel && ' Match'}
        </span>
    )
})
