import { useEffect, useState } from 'react'
import { useTranslation } from 'react-i18next'
import { AppLayout } from '@/components/AppLayout'
import { supabase } from '@/lib/supabase'
import { Loader2, Plus, Search, UserCog, Mail, Phone, Calendar, CheckCircle, XCircle, Clock, Badge, Pencil, Trash2, X } from 'lucide-react'
import toast from 'react-hot-toast'
import { getFriendlyError } from '@/lib/error-utils'

interface SubscriptionPlan {
    id: string
    name: string
}

interface AgentWithSubscription {
    id: string
    name: string
    email: string
    phone: string | null
    status: 'active' | 'inactive' | 'suspended'
    created_at: string
    // Subscription fields
    subscription_id: string | null
    subscription_status: 'active' | 'expired' | 'cancelled' | null
    billing_cycle: 'monthly' | 'yearly' | null
    start_date: string | null
    end_date: string | null
    days_remaining: number | null
    plan_name: string | null
}

export function AgentsPage() {
    const { t } = useTranslation()
    const [agents, setAgents] = useState<AgentWithSubscription[]>([])
    const [isLoading, setIsLoading] = useState(true)
    const [searchQuery, setSearchQuery] = useState('')
    const [editingAgent, setEditingAgent] = useState<AgentWithSubscription | null>(null)
    const [isAddingAgent, setIsAddingAgent] = useState(false)
    const [plans, setPlans] = useState<SubscriptionPlan[]>([])

    useEffect(() => {
        fetchAgents()
    }, [])

    const fetchAgents = async () => {
        try {
            setIsLoading(true)

            // Fetch agents with subscription information
            const { data: agentsData, error: agentsError } = await supabase
                .from('agents')
                .select('*')
                .order('created_at', { ascending: false })

            if (agentsError) throw agentsError

            // Fetch plans
            const { data: plansData } = await supabase.from('subscription_plans').select('id, name')
            if (plansData) setPlans(plansData)

            // Fetch subscriptions for all agents
            const { data: subscriptionsData, error: subscriptionsError } = await supabase
                .from('subscriptions')
                .select(`
          id,
          agent_id,
          status,
          billing_cycle,
          start_date,
          end_date,
          subscription_plans (
            name
          )
        `)
                .order('created_at', { ascending: false })

            if (subscriptionsError) throw subscriptionsError

            // Merge agent and subscription data
            const agentsWithSubs: AgentWithSubscription[] = (agentsData || []).map((agent) => {
                const subscription = (subscriptionsData || []).find((sub: any) => sub.agent_id === agent.id)

                let daysRemaining = null
                if (subscription?.end_date) {
                    const endDate = new Date(subscription.end_date)
                    const today = new Date()
                    daysRemaining = Math.ceil((endDate.getTime() - today.getTime()) / (1000 * 60 * 60 * 24))
                }

                return {
                    id: agent.id,
                    name: agent.name,
                    email: agent.email,
                    phone: agent.phone,
                    status: agent.status,
                    created_at: agent.created_at,
                    subscription_id: subscription?.id || null,
                    subscription_status: subscription?.status || null,
                    billing_cycle: subscription?.billing_cycle || null,
                    start_date: subscription?.start_date || null,
                    end_date: subscription?.end_date || null,
                    days_remaining: daysRemaining,
                    plan_name: (subscription?.subscription_plans as any)?.name || null,
                }
            })

            setAgents(agentsWithSubs)
        } catch (err: any) {
            toast.error(getFriendlyError(err, 'Failed to load agents'))
        } finally {
            setIsLoading(false)
        }
    }

    const deleteAgent = async (id: string, name: string) => {
        if (!confirm(`Delete agent "${name}"? This action cannot be undone and will remove all associated data.`)) {
            return
        }

        try {
            const { error } = await supabase
                .from('agents')
                .delete()
                .eq('id', id)

            if (error) throw error

            // Update local state
            setAgents(agents.filter((a) => a.id !== id))
            toast.success(`Agent "${name}" deleted successfully!`, {
                duration: 4000,
                icon: <Trash2 size={20} />,
                style: { background: '#10b981', color: '#fff' },
            })
        } catch (err: any) {
            const errorMsg = getFriendlyError(err, 'Failed to delete agent')
            toast.error(errorMsg, {
                duration: 5000,
                style: { background: '#ef4444', color: '#fff' },
            })
        }
    }

    const createAgent = async (formData: any) => {
        try {
            // 1. Create Agent
            const { data: newAgent, error: agentError } = await supabase
                .from('agents')
                .insert({
                    name: formData.name,
                    email: formData.email,
                    phone: formData.phone || null,
                    status: formData.status
                })
                .select()
                .single()

            if (agentError) throw agentError

            // 2. Create Subscription
            if (formData.plan_id && newAgent) {
                const { error: subError } = await supabase
                    .from('subscriptions')
                    .insert({
                        agent_id: newAgent.id,
                        plan_id: formData.plan_id,
                        status: formData.subscription_status,
                        billing_cycle: formData.billing_cycle,
                        start_date: formData.start_date || new Date().toISOString(),
                        end_date: formData.end_date || null
                    })

                if (subError) {
                    console.error('Subscription creation failed', subError)
                    toast.error('Agent created but subscription failed')
                }
            }

            toast.success('Agent created successfully')
            setIsAddingAgent(false)
            fetchAgents()
        } catch (error: any) {
            toast.error(getFriendlyError(error, 'Failed to create agent'))
        }
    }

    const updateAgent = async (id: string, updates: Partial<AgentWithSubscription>) => {
        try {
            // 1. Update Agent Details
            const { error: agentError } = await supabase
                .from('agents')
                .update({
                    name: updates.name,
                    email: updates.email,
                    phone: updates.phone,
                    status: updates.status,
                })
                .eq('id', id)

            if (agentError) throw agentError

            // 2. Update Subscription Details (if applicable)
            if (updates.subscription_id) {
                const subUpdates: any = {}
                if (updates.subscription_status) subUpdates.status = updates.subscription_status
                if (updates.billing_cycle) subUpdates.billing_cycle = updates.billing_cycle
                if (updates.start_date) subUpdates.start_date = updates.start_date
                if (updates.end_date) subUpdates.end_date = updates.end_date

                if (Object.keys(subUpdates).length > 0) {
                    const { error: subError } = await supabase
                        .from('subscriptions')
                        .update(subUpdates)
                        .eq('id', updates.subscription_id)

                    if (subError) throw subError
                }
            }

            // Update local state
            setAgents(agents.map((a) => {
                if (a.id !== id) return a

                const updatedAgent = { ...a, ...updates }

                // Recalculate days remaining if end_date changed
                if (updates.end_date) {
                    const endDate = new Date(updates.end_date)
                    const today = new Date()
                    updatedAgent.days_remaining = Math.ceil((endDate.getTime() - today.getTime()) / (1000 * 60 * 60 * 24))
                }

                return updatedAgent
            }))

            toast.success('Agent and subscription updated successfully!', {
                duration: 4000,
                icon: <Pencil size={20} />,
                style: { background: '#10b981', color: '#fff' },
            })

            setEditingAgent(null)
        } catch (err: any) {
            const errorMsg = getFriendlyError(err, 'Failed to update agent')
            toast.error(errorMsg, {
                duration: 5000,
                style: { background: '#ef4444', color: '#fff' },
            })
            throw err
        }
    }

    // Filter agents based on search query
    const filteredAgents = agents.filter((agent) => {
        const query = searchQuery.toLowerCase()
        return (
            agent.name.toLowerCase().includes(query) ||
            agent.email.toLowerCase().includes(query) ||
            (agent.phone && agent.phone.toLowerCase().includes(query))
        )
    })

    const getStatusBadge = (status: string) => {
        switch (status) {
            case 'active':
                return <span className="flex items-center gap-1 px-2 py-1 rounded-full text-xs font-semibold bg-emerald-100 text-emerald-700">
                    <CheckCircle className="w-3 h-3" /> Active
                </span>
            case 'inactive':
                return <span className="flex items-center gap-1 px-2 py-1 rounded-full text-xs font-semibold bg-slate-100 text-slate-700">
                    <XCircle className="w-3 h-3" /> Inactive
                </span>
            case 'suspended':
                return <span className="flex items-center gap-1 px-2 py-1 rounded-full text-xs font-semibold bg-red-100 text-red-700">
                    <XCircle className="w-3 h-3" /> Suspended
                </span>
            case 'expired':
                return <span className="flex items-center gap-1 px-2 py-1 rounded-full text-xs font-semibold bg-amber-100 text-amber-700">
                    <Clock className="w-3 h-3" /> Expired
                </span>
            case 'cancelled':
                return <span className="flex items-center gap-1 px-2 py-1 rounded-full text-xs font-semibold bg-red-100 text-red-700">
                    <XCircle className="w-3 h-3" /> Cancelled
                </span>
            default:
                return <span className="px-2 py-1 rounded-full text-xs font-semibold bg-slate-100 text-slate-500">N/A</span>
        }
    }

    const formatDate = (dateString: string | null) => {
        if (!dateString) return 'N/A'
        return new Date(dateString).toLocaleDateString('en-US', {
            year: 'numeric',
            month: 'short',
            day: 'numeric',
        })
    }

    if (isLoading) {
        return (
            <AppLayout title={t('nav.agents')}>
                <div className="flex items-center justify-center h-full">
                    <Loader2 className="w-8 h-8 animate-spin text-indigo-600" />
                </div>
            </AppLayout>
        )
    }

    return (
        <AppLayout title={t('nav.agents')}>
            <div className="p-4 sm:p-6 lg:p-8 bg-slate-100 min-h-full">
                {/* Header */}
                <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
                    <div>
                        <h1 className="text-2xl sm:text-3xl font-bold text-slate-900 flex items-center gap-2">
                            <UserCog className="w-8 h-8 text-amber-600" />
                            Agents Management
                        </h1>
                        <p className="text-sm text-slate-500 mt-1">View and manage all agents and their subscriptions</p>
                    </div>
                    <div className="flex items-center gap-2">
                        <span className="px-3 py-1.5 rounded-full text-xs font-bold bg-amber-100 text-amber-700">
                            ADMIN ONLY
                        </span>
                        <button
                            onClick={() => setIsAddingAgent(true)}
                            className="flex items-center gap-2 px-4 py-2 bg-indigo-600 text-white rounded-lg hover:bg-indigo-700 transition-colors text-sm font-medium shadow-sm"
                        >
                            <Plus className="w-4 h-4" />
                            Add Agent
                        </button>
                    </div>
                </div>

                {/* Search Bar */}
                <div className="mb-6">
                    <div className="relative max-w-md">
                        <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-slate-400" />
                        <input
                            type="text"
                            value={searchQuery}
                            onChange={(e) => setSearchQuery(e.target.value)}
                            placeholder="Search by name, email, or phone..."
                            className="w-full pl-10 pr-4 py-3 border border-slate-200 rounded-lg focus:outline-none focus:ring-2 focus:ring-amber-500 focus:border-transparent bg-white"
                        />
                    </div>
                </div>

                {/* Stats Cards */}
                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
                    <div className="bg-white rounded-xl p-5 shadow-sm border border-slate-200">
                        <p className="text-sm font-medium text-slate-600 mb-1">Total Agents</p>
                        <p className="text-3xl font-bold text-slate-900">{agents.length}</p>
                    </div>
                    <div className="bg-white rounded-xl p-5 shadow-sm border border-slate-200">
                        <p className="text-sm font-medium text-slate-600 mb-1">Active Agents</p>
                        <p className="text-3xl font-bold text-emerald-600">
                            {agents.filter((a) => a.status === 'active').length}
                        </p>
                    </div>
                    <div className="bg-white rounded-xl p-5 shadow-sm border border-slate-200">
                        <p className="text-sm font-medium text-slate-600 mb-1">Active Subscriptions</p>
                        <p className="text-3xl font-bold text-blue-600">
                            {agents.filter((a) => a.subscription_status === 'active').length}
                        </p>
                    </div>
                    <div className="bg-white rounded-xl p-5 shadow-sm border border-slate-200">
                        <p className="text-sm font-medium text-slate-600 mb-1">Inactive/Suspended</p>
                        <p className="text-3xl font-bold text-red-600">
                            {agents.filter((a) => a.status === 'inactive' || a.status === 'suspended').length}
                        </p>
                    </div>
                </div>

                {/* Agents Table */}
                <div className="bg-white rounded-xl shadow-sm border border-slate-200 overflow-hidden">
                    <div className="overflow-x-auto">
                        <table className="w-full">
                            <thead className="bg-slate-50 border-b border-slate-200">
                                <tr>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Agent
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Contact
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Status
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Subscription
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Billing Cycle
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Start Date
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        End Date
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Days Remaining
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Joined
                                    </th>
                                    <th className="px-4 py-3 text-left text-xs font-semibold text-slate-700 uppercase tracking-wider">
                                        Actions
                                    </th>
                                </tr>
                            </thead>
                            <tbody className="divide-y divide-slate-100">
                                {filteredAgents.length === 0 && (
                                    <tr>
                                        <td colSpan={10} className="px-4 py-8 text-center text-slate-500">
                                            {searchQuery ? 'No agents found matching your search' : 'No agents found'}
                                        </td>
                                    </tr>
                                )}
                                {filteredAgents.map((agent) => (
                                    <tr key={agent.id} className="hover:bg-slate-50 transition-colors">
                                        <td className="px-4 py-4">
                                            <div className="flex items-center gap-3">
                                                <div className="w-10 h-10 rounded-full bg-amber-500 flex items-center justify-center">
                                                    <span className="text-sm font-bold text-white">
                                                        {agent.name.split(' ').map(n => n[0]).join('').toUpperCase().slice(0, 2)}
                                                    </span>
                                                </div>
                                                <div>
                                                    <p className="font-semibold text-slate-900">{agent.name}</p>
                                                </div>
                                            </div>
                                        </td>
                                        <td className="px-4 py-4">
                                            <div className="flex flex-col gap-1">
                                                <div className="flex items-center gap-2 text-sm text-slate-700">
                                                    <Mail className="w-3.5 h-3.5 text-slate-400" />
                                                    <span className="truncate max-w-[200px]" title={agent.email}>{agent.email}</span>
                                                </div>
                                                {agent.phone && (
                                                    <div className="flex items-center gap-2 text-sm text-slate-700">
                                                        <Phone className="w-3.5 h-3.5 text-slate-400" />
                                                        <span>{agent.phone}</span>
                                                    </div>
                                                )}
                                            </div>
                                        </td>
                                        <td className="px-4 py-4">
                                            {getStatusBadge(agent.status)}
                                        </td>
                                        <td className="px-4 py-4">
                                            {agent.subscription_status ? (
                                                <div className="flex flex-col gap-1">
                                                    {getStatusBadge(agent.subscription_status)}
                                                    {agent.plan_name && (
                                                        <span className="text-xs text-slate-500 flex items-center gap-1">
                                                            <Badge className="w-3 h-3" />
                                                            {agent.plan_name}
                                                        </span>
                                                    )}
                                                </div>
                                            ) : (
                                                <span className="text-xs text-slate-400">No subscription</span>
                                            )}
                                        </td>
                                        <td className="px-4 py-4">
                                            {agent.billing_cycle ? (
                                                <span className="px-2 py-1 rounded-full text-xs font-medium bg-indigo-100 text-indigo-700 capitalize">
                                                    {agent.billing_cycle}
                                                </span>
                                            ) : (
                                                <span className="text-xs text-slate-400">N/A</span>
                                            )}
                                        </td>
                                        <td className="px-4 py-4">
                                            <div className="flex items-center gap-2 text-sm text-slate-700">
                                                <Calendar className="w-3.5 h-3.5 text-slate-400" />
                                                {formatDate(agent.start_date)}
                                            </div>
                                        </td>
                                        <td className="px-4 py-4">
                                            <div className="flex items-center gap-2 text-sm text-slate-700">
                                                <Calendar className="w-3.5 h-3.5 text-slate-400" />
                                                {formatDate(agent.end_date)}
                                            </div>
                                        </td>
                                        <td className="px-4 py-4">
                                            {agent.days_remaining !== null ? (
                                                <span className={`px-2 py-1 rounded-full text-xs font-semibold ${agent.days_remaining > 30
                                                    ? 'bg-emerald-100 text-emerald-700'
                                                    : agent.days_remaining > 7
                                                        ? 'bg-amber-100 text-amber-700'
                                                        : 'bg-red-100 text-red-700'
                                                    }`}>
                                                    {agent.days_remaining} days
                                                </span>
                                            ) : (
                                                <span className="text-xs text-slate-400">N/A</span>
                                            )}
                                        </td>
                                        <td className="px-4 py-4">
                                            <span className="text-sm text-slate-700">
                                                {formatDate(agent.created_at)}
                                            </span>
                                        </td>
                                        <td className="px-4 py-4">
                                            <div className="flex items-center gap-2">
                                                <button
                                                    onClick={() => setEditingAgent(agent)}
                                                    className="p-2 hover:bg-indigo-50 text-indigo-600 rounded-lg transition-colors"
                                                    title="Edit agent"
                                                >
                                                    <Pencil className="w-4 h-4" />
                                                </button>
                                                <button
                                                    onClick={() => deleteAgent(agent.id, agent.name)}
                                                    className="p-2 hover:bg-red-50 text-red-600 rounded-lg transition-colors"
                                                    title="Delete agent"
                                                >
                                                    <Trash2 className="w-4 h-4" />
                                                </button>
                                            </div>
                                        </td>
                                    </tr>
                                ))}
                            </tbody>
                        </table>
                    </div>
                </div>

                {/* Summary */}
                {
                    filteredAgents.length > 0 && (
                        <div className="mt-4 text-sm text-slate-500 text-center">
                            Showing {filteredAgents.length} of {agents.length} agents
                        </div>
                    )
                }
            </div >

            {/* Edit Agent Modal */}
            {
                editingAgent && (
                    <EditAgentModal
                        agent={editingAgent}
                        onClose={() => setEditingAgent(null)}
                        onSave={updateAgent}
                    />
                )
            }

            {/* Add Agent Modal */}
            {
                isAddingAgent && (
                    <AddAgentModal
                        onClose={() => setIsAddingAgent(false)}
                        onSave={createAgent}
                        plans={plans}
                    />
                )
            }
        </AppLayout >
    )
}

// Edit Agent Modal Component
function EditAgentModal({
    agent,
    onClose,
    onSave,
}: {
    agent: AgentWithSubscription
    onClose: () => void
    onSave: (id: string, updates: Partial<AgentWithSubscription>) => Promise<void>
}) {
    const [isSubmitting, setIsSubmitting] = useState(false)
    const [formData, setFormData] = useState({
        name: agent.name,
        email: agent.email,
        phone: agent.phone || '',
        status: agent.status,
        // Subscription fields
        subscription_status: agent.subscription_status || 'active',
        billing_cycle: agent.billing_cycle || 'monthly',
        start_date: agent.start_date ? new Date(agent.start_date).toISOString().split('T')[0] : '',
        end_date: agent.end_date ? new Date(agent.end_date).toISOString().split('T')[0] : '',
    })

    const handleSubmit = async (e: React.FormEvent) => {
        e.preventDefault()

        // Basic validation
        if (!formData.name.trim()) {
            toast.error('Name is required')
            return
        }
        if (!formData.email.trim()) {
            toast.error('Email is required')
            return
        }


        // Validate subscription dates if present
        if (formData.start_date && formData.end_date) {
            if (new Date(formData.end_date) < new Date(formData.start_date)) {
                toast.error('End date cannot be before start date')
                return
            }
        }

        setIsSubmitting(true)
        try {
            await onSave(agent.id, {
                ...formData,
                subscription_id: agent.subscription_id
            } as any)
        } catch (error) {
            // Error is already handled in updateAgent function
        } finally {
            setIsSubmitting(false)
        }
    }

    return (
        <>
            {/* Modal Overlay */}
            <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4" onClick={onClose}>
                {/* Modal Content */}
                <div
                    className="bg-white rounded-2xl shadow-2xl w-full max-w-2xl max-h-[90vh] overflow-auto"
                    onClick={(e) => e.stopPropagation()}
                >
                    {/* Modal Header */}
                    <div className="sticky top-0 bg-white border-b border-slate-200 px-6 py-4 flex items-center justify-between rounded-t-2xl">
                        <div>
                            <h2 className="text-xl font-bold text-slate-900">Edit Agent</h2>
                            <p className="text-sm text-slate-500 mt-1">Update agent and subscription information</p>
                        </div>
                        <button
                            onClick={onClose}
                            className="p-2 hover:bg-slate-100 rounded-lg transition-colors"
                            type="button"
                        >
                            <X className="w-5 h-5 text-slate-400" />
                        </button>
                    </div>

                    {/* Modal Body */}
                    <form onSubmit={handleSubmit} className="p-6">
                        <div className="space-y-5">
                            {/* Name Field */}
                            <div>
                                <label className="block text-sm font-medium text-slate-700 mb-2">
                                    Name <span className="text-red-500">*</span>
                                </label>
                                <input
                                    type="text"
                                    value={formData.name}
                                    onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                                    className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                    placeholder="Enter agent name"
                                    required
                                />
                            </div>

                            {/* Email Field */}
                            <div>
                                <label className="block text-sm font-medium text-slate-700 mb-2">
                                    Email <span className="text-red-500">*</span>
                                </label>
                                <input
                                    type="email"
                                    value={formData.email}
                                    onChange={(e) => setFormData({ ...formData, email: e.target.value })}
                                    className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                    placeholder="agent@example.com"
                                    required
                                />
                            </div>

                            {/* Phone Field */}
                            <div>
                                <label className="block text-sm font-medium text-slate-700 mb-2">
                                    Phone
                                </label>
                                <input
                                    type="tel"
                                    value={formData.phone}
                                    onChange={(e) => setFormData({ ...formData, phone: e.target.value })}
                                    className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                    placeholder="+91 123456789"
                                />
                            </div>

                            {/* Status Field */}
                            <div>
                                <label className="block text-sm font-medium text-slate-700 mb-2">
                                    Status <span className="text-red-500">*</span>
                                </label>
                                <select
                                    value={formData.status}
                                    onChange={(e) => setFormData({ ...formData, status: e.target.value as 'active' | 'inactive' | 'suspended' })}
                                    className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                    required
                                >
                                    <option value="active">Active</option>
                                    <option value="inactive">Inactive</option>
                                    <option value="suspended">Suspended</option>
                                </select>
                            </div>



                            {/* Divider for Subscription Details */}
                            <div className="border-t border-slate-200 pt-6 mt-6">
                                <h3 className="text-base font-semibold text-slate-900 mb-4 flex items-center gap-2">
                                    <Badge className="w-4 h-4 text-indigo-600" />
                                    Subscription Details
                                </h3>

                                <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
                                    {/* Subscription Status */}
                                    <div>
                                        <label className="block text-sm font-medium text-slate-700 mb-2">
                                            Status
                                        </label>
                                        <select
                                            value={formData.subscription_status}
                                            onChange={(e) => setFormData({ ...formData, subscription_status: e.target.value as any })}
                                            className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                        >
                                            <option value="active">Active</option>
                                            <option value="expired">Expired</option>
                                            <option value="cancelled">Cancelled</option>
                                        </select>
                                    </div>

                                    {/* Billing Cycle */}
                                    <div>
                                        <label className="block text-sm font-medium text-slate-700 mb-2">
                                            Billing Cycle
                                        </label>
                                        <select
                                            value={formData.billing_cycle}
                                            onChange={(e) => setFormData({ ...formData, billing_cycle: e.target.value as any })}
                                            className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                        >
                                            <option value="monthly">Monthly</option>
                                            <option value="yearly">Yearly</option>
                                        </select>
                                    </div>

                                    {/* Start Date */}
                                    <div>
                                        <label className="block text-sm font-medium text-slate-700 mb-2">
                                            Start Date
                                        </label>
                                        <input
                                            type="date"
                                            value={formData.start_date}
                                            onChange={(e) => setFormData({ ...formData, start_date: e.target.value })}
                                            className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                        />
                                    </div>

                                    {/* End Date */}
                                    <div>
                                        <label className="block text-sm font-medium text-slate-700 mb-2">
                                            End Date
                                        </label>
                                        <input
                                            type="date"
                                            value={formData.end_date}
                                            onChange={(e) => setFormData({ ...formData, end_date: e.target.value })}
                                            className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                        />
                                    </div>
                                </div>
                            </div>
                        </div>

                        {/* Modal Footer */}
                        <div className="flex items-center justify-end gap-3 mt-6 pt-6 border-t border-slate-200">
                            <button
                                type="button"
                                onClick={onClose}
                                className="px-5 py-2.5 text-sm font-medium text-slate-700 bg-white border border-slate-300 rounded-lg hover:bg-slate-50 transition-colors"
                                disabled={isSubmitting}
                            >
                                Cancel
                            </button>
                            <button
                                type="submit"
                                disabled={isSubmitting}
                                className="px-5 py-2.5 text-sm font-medium text-white bg-indigo-600 rounded-lg hover:bg-indigo-700 transition-colors disabled:opacity-50 disabled:cursor-not-allowed flex items-center gap-2"
                            >
                                {isSubmitting ? (
                                    <>
                                        <Loader2 className="w-4 h-4 animate-spin" />
                                        Saving...
                                    </>
                                ) : (
                                    <>
                                        <Pencil className="w-4 h-4" />
                                        Save Changes
                                    </>
                                )}
                            </button>
                        </div>
                    </form >
                </div >
            </div >
        </>
    )
}

function AddAgentModal({
    onClose,
    onSave,
    plans
}: {
    onClose: () => void
    onSave: (data: any) => Promise<void>
    plans: SubscriptionPlan[]
}) {
    const [isSubmitting, setIsSubmitting] = useState(false)
    const [formData, setFormData] = useState({
        name: '',
        email: '',
        phone: '',
        status: 'active',
        plan_id: plans.length > 0 ? plans[0].id : '',
        subscription_status: 'active',
        billing_cycle: 'monthly',
        start_date: new Date().toISOString().split('T')[0],
        end_date: '',
    })

    useEffect(() => {
        if (formData.start_date && formData.billing_cycle) {
            const parts = formData.start_date.split('-')
            if (parts.length === 3) {
                const year = parseInt(parts[0])
                const month = parseInt(parts[1]) - 1
                const day = parseInt(parts[2])

                const date = new Date(year, month, day)

                if (formData.billing_cycle === 'monthly') {
                    date.setMonth(date.getMonth() + 1)
                } else if (formData.billing_cycle === 'yearly') {
                    date.setFullYear(date.getFullYear() + 1)
                }

                const newYear = date.getFullYear()
                const newMonth = String(date.getMonth() + 1).padStart(2, '0')
                const newDay = String(date.getDate()).padStart(2, '0')

                setFormData(prev => ({
                    ...prev,
                    end_date: `${newYear}-${newMonth}-${newDay}`
                }))
            }
        }
    }, [formData.start_date, formData.billing_cycle])

    const handleSubmit = async (e: React.FormEvent) => {
        e.preventDefault()

        if (!formData.name.trim()) {
            toast.error('Name is required')
            return
        }
        if (!formData.email.trim()) {
            toast.error('Email is required')
            return
        }

        // Validate subscription dates if present
        if (formData.start_date && formData.end_date) {
            if (new Date(formData.end_date) < new Date(formData.start_date)) {
                toast.error('End date cannot be before start date')
                return
            }
        }

        setIsSubmitting(true)
        try {
            await onSave(formData)
        } finally {
            setIsSubmitting(false)
        }
    }

    return (
        <div className="fixed inset-0 bg-black/50 z-50 flex items-center justify-center p-4" onClick={onClose}>
            <div
                className="bg-white rounded-2xl shadow-2xl w-full max-w-2xl max-h-[90vh] overflow-auto"
                onClick={(e) => e.stopPropagation()}
            >
                <div className="sticky top-0 bg-white border-b border-slate-200 px-6 py-4 flex items-center justify-between rounded-t-2xl">
                    <div>
                        <h2 className="text-xl font-bold text-slate-900">Add New Agent</h2>
                        <p className="text-sm text-slate-500 mt-1">Create a new agent profile and subscription</p>
                    </div>
                    <button
                        onClick={onClose}
                        className="p-2 hover:bg-slate-100 rounded-lg transition-colors"
                        type="button"
                    >
                        <X className="w-5 h-5 text-slate-400" />
                    </button>
                </div>

                <form onSubmit={handleSubmit} className="p-6">
                    <div className="space-y-5">
                        <div>
                            <label className="block text-sm font-medium text-slate-700 mb-2">
                                Name <span className="text-red-500">*</span>
                            </label>
                            <input
                                type="text"
                                value={formData.name}
                                onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                                className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                placeholder="Enter agent name"
                                required
                            />
                        </div>

                        <div>
                            <label className="block text-sm font-medium text-slate-700 mb-2">
                                Email <span className="text-red-500">*</span>
                            </label>
                            <input
                                type="email"
                                value={formData.email}
                                onChange={(e) => setFormData({ ...formData, email: e.target.value })}
                                className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                placeholder="agent@example.com"
                                required
                            />
                        </div>

                        <div>
                            <label className="block text-sm font-medium text-slate-700 mb-2">
                                Phone
                            </label>
                            <input
                                type="tel"
                                value={formData.phone}
                                onChange={(e) => setFormData({ ...formData, phone: e.target.value })}
                                className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                placeholder="+91 123456789"
                            />
                        </div>

                        <div>
                            <label className="block text-sm font-medium text-slate-700 mb-2">
                                Status <span className="text-red-500">*</span>
                            </label>
                            <select
                                value={formData.status}
                                onChange={(e) => setFormData({ ...formData, status: e.target.value as any })}
                                className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                            >
                                <option value="active">Active</option>
                                <option value="inactive">Inactive</option>
                                <option value="suspended">Suspended</option>
                            </select>
                        </div>

                        <div className="border-t border-slate-200 pt-6 mt-6">
                            <h3 className="text-base font-semibold text-slate-900 mb-4 flex items-center gap-2">
                                <Badge className="w-4 h-4 text-indigo-600" />
                                Subscription Details
                            </h3>

                            <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
                                <div>
                                    <label className="block text-sm font-medium text-slate-700 mb-2">
                                        Plan <span className="text-red-500">*</span>
                                    </label>
                                    <select
                                        value={formData.plan_id}
                                        onChange={(e) => setFormData({ ...formData, plan_id: e.target.value })}
                                        className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                        required
                                    >
                                        <option value="" disabled>Select a plan</option>
                                        {plans.map((plan) => (
                                            <option key={plan.id} value={plan.id}>
                                                {plan.name}
                                            </option>
                                        ))}
                                    </select>
                                </div>
                                <div>
                                    <label className="block text-sm font-medium text-slate-700 mb-2">
                                        Billing Cycle
                                    </label>
                                    <select
                                        value={formData.billing_cycle}
                                        onChange={(e) => setFormData({ ...formData, billing_cycle: e.target.value })}
                                        className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                    >
                                        <option value="monthly">Monthly</option>
                                        <option value="yearly">Yearly</option>
                                    </select>
                                </div>
                                <div>
                                    <label className="block text-sm font-medium text-slate-700 mb-2">
                                        Start Date
                                    </label>
                                    <input
                                        type="date"
                                        value={formData.start_date}
                                        onChange={(e) => setFormData({ ...formData, start_date: e.target.value })}
                                        className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                    />
                                </div>
                                <div>
                                    <label className="block text-sm font-medium text-slate-700 mb-2">
                                        End Date
                                    </label>
                                    <input
                                        type="date"
                                        value={formData.end_date}
                                        onChange={(e) => setFormData({ ...formData, end_date: e.target.value })}
                                        className="w-full px-4 py-2.5 border border-slate-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
                                    />
                                </div>
                            </div>
                        </div>
                    </div>

                    <div className="flex items-center justify-end gap-3 mt-6 pt-6 border-t border-slate-200">
                        <button
                            type="button"
                            onClick={onClose}
                            className="px-5 py-2.5 text-sm font-medium text-slate-700 bg-white border border-slate-300 rounded-lg hover:bg-slate-50 transition-colors"
                            disabled={isSubmitting}
                        >
                            Cancel
                        </button>
                        <button
                            type="submit"
                            disabled={isSubmitting}
                            className="px-5 py-2.5 text-sm font-medium text-white bg-indigo-600 rounded-lg hover:bg-indigo-700 transition-colors disabled:opacity-50 disabled:cursor-not-allowed flex items-center gap-2"
                        >
                            {isSubmitting ? (
                                <>
                                    <Loader2 className="w-4 h-4 animate-spin" />
                                    Creating...
                                </>
                            ) : (
                                <>
                                    <Plus className="w-4 h-4" />
                                    Create Agent
                                </>
                            )}
                        </button>
                    </div>
                </form>
            </div >
        </div >
    )
}

