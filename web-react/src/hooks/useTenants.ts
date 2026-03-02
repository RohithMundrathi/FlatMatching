import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import { useAuth } from '@/contexts/auth-context'
import { getTenants, createTenant, updateTenant, deleteTenant } from '@/lib/api'
import type { Tenant } from '@/lib/database'
import toast from 'react-hot-toast'
import { getFriendlyError } from '@/lib/error-utils'

/**
 * Hook for fetching and managing tenants (leads) with React Query.
 * Provides automatic caching, background refetching, and optimistic updates.
 */
export function useTenants() {
    const { agentId } = useAuth()
    const queryClient = useQueryClient()

    // Fetch all tenants
    const query = useQuery({
        queryKey: ['tenants', agentId],
        queryFn: getTenants,
        enabled: !!agentId,
        staleTime: 5 * 60 * 1000, // Consider data fresh for 5 minutes
    })

    // Create mutation
    const createMutation = useMutation({
        mutationFn: (data: Omit<Tenant, 'id' | 'created_at' | 'updated_at'>) => createTenant(data),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['tenants', agentId] })
            toast.success('Lead added successfully')
        },
        onError: (error: Error) => {
            toast.error(getFriendlyError(error, 'Failed to add lead'))
        },
    })

    // Update mutation
    const updateMutation = useMutation({
        mutationFn: ({ id, updates }: { id: string; updates: Partial<Tenant> }) => updateTenant(id, updates),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['tenants', agentId] })
            toast.success('Lead updated successfully')
        },
        onError: (error: Error) => {
            toast.error(getFriendlyError(error, 'Failed to update lead'))
        },
    })

    // Delete mutation
    const deleteMutation = useMutation({
        mutationFn: (id: string) => deleteTenant(id),
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['tenants', agentId] })
            toast.success('Lead deleted successfully')
        },
        onError: (error: Error) => {
            toast.error(getFriendlyError(error, 'Failed to delete lead'))
        },
    })

    return {
        // Data
        tenants: query.data ?? [],
        isLoading: query.isLoading,
        isError: query.isError,
        error: query.error,

        // Refetch
        refetch: query.refetch,

        // Mutations
        createTenant: createMutation.mutate,
        updateTenant: updateMutation.mutate,
        deleteTenant: deleteMutation.mutate,

        // Mutation states
        isCreating: createMutation.isPending,
        isUpdating: updateMutation.isPending,
        isDeleting: deleteMutation.isPending,
    }
}
