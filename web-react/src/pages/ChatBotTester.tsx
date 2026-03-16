import React, { useState, useRef, useEffect } from 'react';
import { useAuth } from '@/contexts/auth-context';
import { Send, Bot, User, RefreshCw, Loader2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { formatRelative } from 'date-fns';
import ReactMarkdown from 'react-markdown';
import remarkGfm from 'remark-gfm';

// Helper to format whatsapp bold text *word* to markdown **word**
const formatWhatsAppToMarkdown = (text: string) => {
    return text.replace(/\*(.*?)\*/g, '**$1**');
};

interface Message {
    id: string;
    role: 'user' | 'bot';
    content: string;
    timestamp: Date;
}

export function ChatBotTester() {
    const { user, agentId, agentName } = useAuth();
    const phone = (user?.user_metadata?.phone as string) || (user?.email ?? 'TEST-WEB-SESSION');

    const [messages, setMessages] = useState<Message[]>([
        {
            id: 'init',
            role: 'bot',
            content: 'Hello! I am your real estate assistant. How can I help you find a flat today?',
            timestamp: new Date()
        }
    ]);
    const [input, setInput] = useState('');
    const [isLoading, setIsLoading] = useState(false);
    const messagesEndRef = useRef<HTMLDivElement>(null);

    const scrollToBottom = () => {
        messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
    };

    useEffect(() => {
        scrollToBottom();
    }, [messages]);

    const handleSend = async () => {
        if (!input.trim() || !agentId) return;

        const userMessage: Message = {
            id: Date.now().toString(),
            role: 'user',
            content: input.trim(),
            timestamp: new Date()
        };

        setMessages(prev => [...prev, userMessage]);
        setInput('');
        setIsLoading(true);

        try {
            const isReset = input.trim().toLowerCase() === 'reset';

            // Logic to determine the backend URL
            // Default to deriving from Supabase URL (production/staging behavior)
            // Added optional chaining and fallback to prevent crashes if VITE_SUPABASE_URL is missing
            let baseUrl = import.meta.env.VITE_SUPABASE_URL?.replace('/v1', '').replace('supabase', 'whatsapp-bot') || '';

            // Priority for local testing:
            // 1. Check if VITE_BOT_URL is explicitly set in .env
            // 2. If running on localhost, default to the standard PHP development port 8000 (standard for php -S)
            if (import.meta.env.VITE_BOT_URL) {
                baseUrl = import.meta.env.VITE_BOT_URL;
            } else if (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1') {
                baseUrl = 'http://localhost:8000';
            }

            const response = await fetch(`${baseUrl}/test-chat.php`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify({
                    message: isReset ? 'reset' : input.trim(),
                    agentId,
                    phone
                })
            });

            const data = await response.json();

            if (data.status === 'ok') {
                const botMessage: Message = {
                    id: (Date.now() + 1).toString(),
                    role: 'bot',
                    content: data.reply || (isReset ? 'Conversation history cleared!' : 'No response generated.'),
                    timestamp: new Date()
                };
                setMessages(prev => [...prev, botMessage]);
            } else {
                throw new Error(data.reply || data.reason || 'Unknown error');
            }
        } catch (error: any) {
            console.error('Chat error:', error);
            const errorMessage: Message = {
                id: (Date.now() + 1).toString(),
                role: 'bot',
                content: `Error: ${error.message || 'Failed to reach chatbot endpoint. Please check if PHP server is running on the correct port and accessible.'}`,
                timestamp: new Date()
            };
            setMessages(prev => [...prev, errorMessage]);
        } finally {
            setIsLoading(false);
        }
    };

    const handleKeyDown = (e: React.KeyboardEvent) => {
        if (e.key === 'Enter' && !e.shiftKey) {
            e.preventDefault();
            handleSend();
        }
    };

    const handleClear = async () => {
        setMessages([{
            id: 'init',
            role: 'bot',
            content: 'Clearing history...',
            timestamp: new Date()
        }]);

        setInput('reset');
        // Using setTimeout to allow state update before sending
        setTimeout(() => {
            handleSend();
        }, 100);
    };

    return (
        <div className="max-w-4xl mx-auto py-8 px-4 h-[calc(100vh-4rem)] flex flex-col">
            <div className="mb-6 flex items-center justify-between">
                <div>
                    <h1 className="text-2xl font-bold text-slate-900">WhatsApp Bot Tester</h1>
                    <p className="text-slate-500 mt-1">Test your real estate AI assistant before deploying.</p>
                </div>
                <Button variant="outline" onClick={handleClear} disabled={isLoading} className="gap-2">
                    <RefreshCw className="h-4 w-4" />
                    Reset Chat
                </Button>
            </div>

            <div className="flex-1 bg-white rounded-2xl shadow-sm border border-slate-200 overflow-hidden flex flex-col">
                {/* Chat Messages */}
                <div className="flex-1 overflow-y-auto p-4 space-y-6">
                    {!agentId && (
                        <div className="p-4 bg-amber-50 text-amber-800 rounded-lg text-sm mb-4">
                            <strong>Warning:</strong> No agent context found. Chatbot requires an active logged-in Agent ID to filter properties.
                        </div>
                    )}

                    {messages.map((msg) => (
                        <div
                            key={msg.id}
                            className={`flex gap-4 ${msg.role === 'user' ? 'flex-row-reverse' : ''}`}
                        >
                            <div
                                className={`flex-shrink-0 w-8 h-8 rounded-full flex items-center justify-center ${msg.role === 'user' ? 'bg-indigo-100 text-indigo-600' : 'bg-green-100 text-green-600'
                                    }`}
                            >
                                {msg.role === 'user' ? <User className="h-5 w-5" /> : <Bot className="h-5 w-5" />}
                            </div>

                            <div
                                className={`max-w-[75%] rounded-2xl px-5 py-3 ${msg.role === 'user'
                                    ? 'bg-indigo-600 text-white rounded-tr-none'
                                    : 'bg-slate-100 text-slate-800 rounded-tl-none'
                                    }`}
                            >
                                <div className="prose prose-sm max-w-none dark:prose-invert">
                                    {msg.role === 'bot' ? (
                                        <ReactMarkdown remarkPlugins={[remarkGfm]}>
                                            {formatWhatsAppToMarkdown(msg.content)}
                                        </ReactMarkdown>
                                    ) : (
                                        <p className="whitespace-pre-wrap m-0">{msg.content}</p>
                                    )}
                                </div>
                                <div
                                    className={`text-[10px] mt-2 ${msg.role === 'user' ? 'text-indigo-200' : 'text-slate-400'
                                        }`}
                                >
                                    {formatRelative(msg.timestamp, new Date())}
                                </div>
                            </div>
                        </div>
                    ))}
                    {isLoading && (
                        <div className="flex gap-4">
                            <div className="flex-shrink-0 w-8 h-8 rounded-full flex items-center justify-center bg-green-100 text-green-600">
                                <Bot className="h-5 w-5" />
                            </div>
                            <div className="bg-slate-100 rounded-2xl px-5 py-3 rounded-tl-none flex items-center gap-2 text-slate-500">
                                <Loader2 className="h-4 w-4 animate-spin" />
                                Typing...
                            </div>
                        </div>
                    )}
                    <div ref={messagesEndRef} />
                </div>

                {/* Input Area */}
                <div className="p-4 border-t border-slate-200 bg-slate-50">
                    <div className="flex gap-3">
                        <textarea
                            value={input}
                            onChange={(e) => setInput(e.target.value)}
                            onKeyDown={handleKeyDown}
                            placeholder="Type a message... (e.g. 'Any 2BHK in Jubilee Hills?')"
                            className="flex-1 resize-none rounded-xl border border-slate-300 px-4 py-3 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-transparent min-h-[50px] max-h-[150px]"
                            rows={1}
                            disabled={isLoading || !agentId}
                        />
                        <Button
                            onClick={handleSend}
                            disabled={!input.trim() || isLoading || !agentId}
                            className="px-6 rounded-xl bg-indigo-600 hover:bg-indigo-700 h-auto"
                        >
                            <Send className="h-5 w-5" />
                        </Button>
                    </div>
                    <div className="text-xs text-slate-400 mt-2 text-center">
                        Press Enter to send, Shift + Enter for new line. Tested behavior will mimic WhatsApp integration closely.
                    </div>
                </div>
            </div>
        </div>
    );
}
