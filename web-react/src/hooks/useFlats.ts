import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { useAuth } from '@/contexts/auth-context'
import { getFlats, createFlat, updateFlat, deleteFlat } from '@/lib/api'
import type { Flat } from '@/lib/database'
import toast from 'react-hot-toast'
import { getFriendlyError } from '@/lib/error-utils'

/**
 * Hook for fetching and managing flats (properties) with React Query.
 * Provides automatic caching, background refetching, and optimistic updates.
 */
export function useFlats() {
    const { agentId } = useAuth()
    const queryClient = useQueryClient()

    // Fetch all flats
    const query = useQuery({
        queryKey: ['flats', agentId],
        queryFn: getFlats,
        enabled: !!agentId,
        staleTime: 5 * 60 * 1000, // Consider data fresh for 5 minutes
    })

    // Create mutation
    const createMutation = useMutation({
        mutationFn: (data: Omit<Flat, 'id' | 'created_at' | 'updated_at'>) => createFlat(data),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['flats', agentId] })
            toast.success('Property added successfully')
        },
        onError: (error: Error) => {
            toast.error(getFriendlyError(error, 'Failed to add property'))
        },
    })

    // Update mutation
    const updateMutation = useMutation({
        mutationFn: ({ id, updates }: { id: string; updates: Partial<Flat> }) => updateFlat(id, updates),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['flats', agentId] })
            toast.success('Property updated successfully')
        },
        onError: (error: Error) => {
            toast.error(getFriendlyError(error, 'Failed to update property'))
        },
    })

    // Delete mutation
    const deleteMutation = useMutation({
        mutationFn: (id: string) => deleteFlat(id),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['flats', agentId] })
            toast.success('Property deleted successfully')
        },
        onError: (error: Error) => {
            toast.error(getFriendlyError(error, 'Failed to delete property'))
        },
    })

    return {
        // Data
        flats: query.data ?? [],
        isLoading: query.isLoading,
        isError: query.isError,
        error: query.error,

        // Refetch
        refetch: query.refetch,

        // Mutations
        createFlat: createMutation.mutate,
        updateFlat: updateMutation.mutate,
        deleteFlat: deleteMutation.mutate,

        // Mutation states
        isCreating: createMutation.isPending,
        isUpdating: updateMutation.isPending,
        isDeleting: deleteMutation.isPending,
    }
}
