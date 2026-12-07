"""Attribute, event, and span-name constants used by DevHarness tracing.

The ``gen_ai.*`` names follow the OpenTelemetry GenAI semantic conventions,
which are still in *Development* status. Keeping every name here means a
convention rename is a one-file change.
"""

from __future__ import annotations

# --- GenAI semantic conventions -------------------------------------------

GEN_AI_OPERATION_NAME = "gen_ai.operation.name"
GEN_AI_PROVIDER_NAME = "gen_ai.provider.name"
GEN_AI_REQUEST_MODEL = "gen_ai.request.model"
GEN_AI_RESPONSE_MODEL = "gen_ai.response.model"
GEN_AI_RESPONSE_FINISH_REASONS = "gen_ai.response.finish_reasons"
GEN_AI_USAGE_INPUT_TOKENS = "gen_ai.usage.input_tokens"
GEN_AI_USAGE_OUTPUT_TOKENS = "gen_ai.usage.output_tokens"
GEN_AI_USAGE_CACHE_READ_INPUT_TOKENS = "gen_ai.usage.cache_read.input_tokens"
GEN_AI_USAGE_CACHE_WRITE_INPUT_TOKENS = "gen_ai.usage.cache_write.input_tokens"
GEN_AI_CONVERSATION_ID = "gen_ai.conversation.id"
GEN_AI_AGENT_NAME = "gen_ai.agent.name"
GEN_AI_TOOL_NAME = "gen_ai.tool.name"
GEN_AI_TOOL_CALL_ID = "gen_ai.tool.call.id"
GEN_AI_TOOL_TYPE = "gen_ai.tool.type"
GEN_AI_TOOL_CALL_ARGUMENTS = "gen_ai.tool.call.arguments"
GEN_AI_TOOL_CALL_RESULT = "gen_ai.tool.call.result"
GEN_AI_INPUT_MESSAGES = "gen_ai.input.messages"
GEN_AI_OUTPUT_MESSAGES = "gen_ai.output.messages"
GEN_AI_SYSTEM_INSTRUCTIONS = "gen_ai.system_instructions"

ERROR_TYPE = "error.type"

OPERATION_INVOKE_AGENT = "invoke_agent"
OPERATION_CHAT = "chat"
OPERATION_EXECUTE_TOOL = "execute_tool"

TOOL_TYPE_FUNCTION = "function"
TOOL_TYPE_EXTENSION = "extension"

# --- DevHarness-specific attributes ------------------------------------------

DEVHARNESS_SOURCE = "devharness.source"
DEVHARNESS_CANCELLED = "devharness.cancelled"
DEVHARNESS_TURN_ID = "devharness.turn.id"
DEVHARNESS_TURN_PRIORITY = "devharness.turn.priority"
DEVHARNESS_TURN_QUEUE_WAIT_MS = "devharness.turn.queue_wait_ms"
DEVHARNESS_TURN_STEPS = "devharness.turn.steps"
DEVHARNESS_TURN_LLM_CALLS = "devharness.turn.llm_calls"
DEVHARNESS_TURN_TOOL_CALLS = "devharness.turn.tool_calls"
DEVHARNESS_CONTEXT_TOKENS = "devharness.context.tokens"
DEVHARNESS_CONTEXT_WINDOW = "devharness.context.window"
DEVHARNESS_CONTEXT_USAGE_ESTIMATED = "devharness.context.usage_estimated"
DEVHARNESS_TOOLS_EXPOSED = "devharness.tools.exposed"
DEVHARNESS_TOOL_STEP = "devharness.tool.step"
DEVHARNESS_TOOL_OPERATION_ID = "devharness.tool.operation_id"
DEVHARNESS_TOOL_RECOVERY_MODE = "devharness.tool.recovery_mode"
DEVHARNESS_TOOL_DENIED_BY = "devharness.tool.denied_by"
DEVHARNESS_TOOL_SUCCESS = "devharness.tool.success"
DEVHARNESS_TOOL_RESULT_LENGTH = "devharness.tool.result_length"
DEVHARNESS_MCP_SERVER = "devharness.mcp.server"
DEVHARNESS_HOOK_EVENT = "devharness.hook.event"
DEVHARNESS_HOOK_HANDLER_COUNT = "devharness.hook.handler_count"
DEVHARNESS_HOOK_DECISION = "devharness.hook.decision"
DEVHARNESS_HOOK_SUCCESS = "devharness.hook.success"
DEVHARNESS_TASK_ID = "devharness.task.id"
DEVHARNESS_TASK_AGENT_TYPE = "devharness.task.agent_type"
DEVHARNESS_TASK_PARENT_SESSION_ID = "devharness.task.parent_session_id"
DEVHARNESS_COMPACTION_STRATEGY = "devharness.compaction.strategy"
DEVHARNESS_COMPACTION_INPUT_TOKENS = "devharness.compaction.input_tokens"
DEVHARNESS_COMPACTION_OUTPUT_TOKENS = "devharness.compaction.output_tokens"
DEVHARNESS_COMPACTION_GENERATION = "devharness.compaction.generation"

SPAN_PREPARE_CONTEXT = "devharness.prepare_context"
SPAN_COMPACT_CONTEXT = "devharness.compact_context"
SPAN_HOOK_PREFIX = "devharness.hook"

# Denial reasons for ``devharness.tool.denied_by``.
DENIED_BY_CAPABILITY = "capability"
DENIED_BY_HOOK = "hook"
DENIED_BY_LIMIT = "limit"
DENIED_BY_ARGUMENTS = "arguments"

# --- OpenInference aliases (optional dual-write) ---------------------------

OPENINFERENCE_SPAN_KIND = "openinference.span.kind"
OPENINFERENCE_SPAN_KINDS = {
    OPERATION_INVOKE_AGENT: "AGENT",
    OPERATION_CHAT: "LLM",
    OPERATION_EXECUTE_TOOL: "TOOL",
}
OPENINFERENCE_ALIASES = {
    GEN_AI_PROVIDER_NAME: "llm.provider",
    GEN_AI_REQUEST_MODEL: "llm.model_name",
    GEN_AI_USAGE_INPUT_TOKENS: "llm.token_count.prompt",
    GEN_AI_USAGE_OUTPUT_TOKENS: "llm.token_count.completion",
    GEN_AI_TOOL_NAME: "tool.name",
    GEN_AI_TOOL_CALL_ARGUMENTS: "input.value",
    GEN_AI_TOOL_CALL_RESULT: "output.value",
    GEN_AI_INPUT_MESSAGES: "input.value",
    GEN_AI_OUTPUT_MESSAGES: "output.value",
}

# Agent events that are mirrored onto the active span. ``message.chunk``,
# ``message.reasoning`` and ``llm.usage`` are excluded: stream deltas are too
# chatty, and usage is recorded as attributes on the ``chat`` span instead.
MIRRORED_EVENT_PREFIXES = ("turn.", "tool.", "provider.", "context.", "memory.")
UNMIRRORED_EVENTS = frozenset({"llm.usage", "message.chunk", "message.reasoning"})
