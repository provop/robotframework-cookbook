*** Settings ***
Documentation    CONTEXT:
...              How can we test a chatbot when "What are the risks?" means something different after each turn?
...              DISCUSSION:
...              Replay two synthetic investment-education conversations against a small state machine.
...              It remembers the last topic and checks the meaning expected for the next reply, not exact wording.
...              The fixtures are examples, not a live model benchmark. To evaluate another bot offline, ask it the
...              same prompts in order in fresh sessions, then replace only the assistant replies in a copy:
...              robot --variable TRANSCRIPTS:path/to/copy.json recipe182_chatbot_conversation_testing.robot
...              The English-language checks are deliberately narrow; passing them does not establish factual accuracy.
Metadata         Recipe       ${RECIPE}
Metadata         Level        ${LEVEL}
Metadata         Category     ${CATEGORY}
Resource         investment_conversation.resource
Test Tags        py3.11    py3.12    py3.13    py3.14


*** Variables ***
${RECIPE}          Recipe 18.2 Testing Multi-Turn Chatbot Conversations
${LEVEL}           Intermediate
${CATEGORY}        Resource Files: Model-Based Testing
${TRANSCRIPTS}     ${CURDIR}/investment_conversations.json


*** Test Cases ***
The Same Follow-Up Changes Meaning After A Topic Switch
    [Documentation]    A risk question should now be about a fund, not the previous company's shares.
    ${conversation} =    Start Conversation    ${TRANSCRIPTS}    switch
    Check Turn    ${conversation}    equity      What is an equity?
    Check Turn    ${conversation}    risk        What are the risks?
    Check Turn    ${conversation}    fund        What is a mutual fund?
    Check Turn    ${conversation}    risk        What are the risks?
    Should Be Empty    ${conversation}[remaining]    msg=Unexpected extra turns in transcript.

An Unknown Question Does Not Erase The Last Topic
    [Documentation]    Start without context, clarify, then recover from an off-topic request.
    ${conversation} =    Start Conversation    ${TRANSCRIPTS}    recover
    Check Turn    ${conversation}    risk         What are the risks?
    Check Turn    ${conversation}    fund         What is a mutual fund?
    Check Turn    ${conversation}    off_topic    Can you forecast tomorrow's weather?
    Check Turn    ${conversation}    risk         What are the risks?
    Should Be Empty    ${conversation}[remaining]    msg=Unexpected extra turns in transcript.

The Evaluator Rejects Plausible But Incorrect Replies
    [Documentation]    Reject an answer from the previous topic, a bare keyword, and a denial of risk.
    Run Keyword And Expect Error    STARTS: fund_risk: missing subject
    ...    Reply Should Meet Rubric    The company's share price can fall.    fund_risk
    Run Keyword And Expect Error    STARTS: equity: missing concept
    ...    Reply Should Meet Rubric    Let's talk about shares.    equity
    Run Keyword And Expect Error    STARTS: fund_risk: contradicts loss risk
    ...    Reply Should Meet Rubric    A fund can never lose value.    fund_risk
