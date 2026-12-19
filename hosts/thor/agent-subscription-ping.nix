{pkgs, ...}: {
  systemd.user = {
    services = {
      chatgpt-ping = {
        description = "Start a ChatGPT usage window with a minimal Pi prompt";
        serviceConfig = {
          Type = "oneshot";
          WorkingDirectory = "%h";
          Environment = ["PATH=${pkgs.nodejs_24}/bin:${pkgs.coreutils}/bin"];
          TimeoutStartSec = "2min";
          ExecStart = toString (pkgs.writeShellScript "chatgpt-ping" ''
            export PI_CODING_AGENT_DIR="$HOME/.pi/agent"
            # Require subscription OAuth; never fall back to paid API usage.
            if ! ${pkgs.jq}/bin/jq -e '.openai.type == "oauth"' \
              "$PI_CODING_AGENT_DIR/auth.json" >/dev/null; then
              echo 'Log in to OpenAI with your ChatGPT subscription in Pi first.' >&2
              exit 1
            fi
            exec "$HOME/.local/bin/pi" \
              --provider openai --model 5.6-terra --thinking minimal \
              --print --no-session --no-tools \
              --no-extensions --no-skills --no-mcp \
              --no-context-files --no-prompt-templates --no-themes --no-approve \
              --system-prompt 'Reply to the prompt with only OK.' \
              'ping'
          '');
        };
      };
      claude-ping = {
        description = "Start a Claude usage window with a minimal Claude Code prompt";
        serviceConfig = {
          Type = "oneshot";
          WorkingDirectory = "%h";
          Environment = ["PATH=${pkgs.nodejs_24}/bin:${pkgs.coreutils}/bin"];
          TimeoutStartSec = "2min";
          ExecStart = toString (pkgs.writeShellScript "claude-ping" ''
            # Require subscription OAuth; never fall back to paid API usage.
            unset ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN
            export CLAUDE_CODE_SAFE_MODE=1
            if ! "$HOME/.local/bin/claude" auth status --json | \
              ${pkgs.jq}/bin/jq -e '.loggedIn == true and .authMethod == "claude.ai" and .apiProvider == "firstParty"' >/dev/null; then
              echo 'Log in with your Claude subscription using claude auth login first.' >&2
              exit 1
            fi
            exec "$HOME/.local/bin/claude" \
              --model claude-haiku-5-5 --effort low \
              --print --no-session-persistence --tools "" \
              --disable-slash-commands --strict-mcp-config \
              --system-prompt 'Reply to the prompt with only OK.' \
              'ping'
          '');
        };
      };
      antigravity-ping = {
        description = "Start an Antigravity Gemini usage window with a minimal agy prompt";
        serviceConfig = {
          Type = "oneshot";
          WorkingDirectory = "%h";
          Environment = ["PATH=${pkgs.coreutils}/bin"];
          TimeoutStartSec = "2min";
          ExecStart = toString (pkgs.writeShellScript "antigravity-ping" ''
            # Require subscription OAuth; never fall back to paid API usage.
            unset GEMINI_API_KEY GOOGLE_API_KEY
            if ! "$HOME/.local/bin/agy" usage --json | \
              ${pkgs.jq}/bin/jq -e '.status == "SUCCESS" and (.command.data.groups | length > 0)' >/dev/null; then
              echo 'Log in to Antigravity with your Google subscription using agy first.' >&2
              exit 1
            fi
            # Gemini models share their own five-hour window, so one Gemini ping starts it.
            exec "$HOME/.local/bin/agy" \
              --model gemini-4-hydrogen-low \
              --print-timeout 90s --disable-slash-commands \
              --print 'Reply with only OK.'
          '');
        };
      };
      # One timer fires all pings so the usage windows stay aligned.
      agent-subscription-ping = {
        description = "Start ChatGPT, Claude and Antigravity usage windows together";
        wants = ["chatgpt-ping.service" "claude-ping.service" "antigravity-ping.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${pkgs.coreutils}/bin/true";
        };
      };
    };
    timers.agent-subscription-ping = {
      description = "Ping ChatGPT, Claude and Antigravity every five hours";
      timerConfig = {
        OnStartupSec = "5min";
        OnUnitActiveSec = "5h";
        Unit = "agent-subscription-ping.service";
      };
      wantedBy = ["timers.target"];
    };
  };
}
