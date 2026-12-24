*** Settings ***
Documentation    Reusable state and reply checks. The transcript supplies replies; the test supplies expected intents.
Library          Collections
Library          OperatingSystem


*** Variables ***
# Each rubric needs both the right subject and an idea about it; allow alternative phrasings.
&{SUBJECT}
...    equity=(?i)\\b(shares?|stock|equit(y|ies))\\b
...    fund=(?i)\\b(mutual fund|funds?)\\b
...    equity_risk=(?i)\\b(shares?|stock|company)\\b
...    fund_risk=(?i)\\b(funds?|holdings|portfolio)\\b
...    clarify=(?i)\\b(which|clarify|do you mean)\\b
...    fallback=(?i)\\b(cannot|can't|unable|outside)\\b
&{CONCEPT}
...    equity=(?i)\\b(ownership|stake|part of|own)\\b
...    fund=(?i)\\b(pool(s|ed)?|combin(e|es|ed))\\b
...    equity_risk=(?i)\\b(fall|lose|drop|decline)\\b
...    fund_risk=(?i)\\b(fall|lose|drop|decline)\\b
...    clarify=(?i)\\b(equit(y|ies)|shares?|mutual funds?)\\b
...    fallback=(?i)\\b(finance|investing|investments?)\\b


*** Keywords ***
Start Conversation
    [Documentation]    Load one independent transcript and reset its active topic.
    [Arguments]    ${path}    ${scenario}
    ${raw} =    Get File    ${path}    encoding=UTF-8
    ${dialogues} =    Evaluate    json.loads($raw)    modules=json
    VAR    &{conversation} =    remaining=${dialogues}[${scenario}]    topic=no_topic
    RETURN    ${conversation}

Check Turn
    [Documentation]    Align the input, evaluate the reply, and carry the topic into the next turn.
    [Arguments]    ${conversation}    ${intent}    ${expected_question}
    Should Not Be Empty    ${conversation}[remaining]    msg=Missing turn for: ${expected_question}
    ${turn} =    Remove From List    ${conversation}[remaining]    0
    Should Be Equal    ${turn}[user]    ${expected_question}
    ${next_topic}    ${rubric} =    Next Expectation    ${conversation}[topic]    ${intent}
    Reply Should Meet Rubric    ${turn}[assistant]    ${rubric}
    Set To Dictionary    ${conversation}    topic=${next_topic}

Next Expectation
    [Documentation]    A definition selects a topic; a follow-up or fallback leaves the topic unchanged.
    [Arguments]    ${previous}    ${intent}
    IF    $intent in ('equity', 'fund')
        RETURN    ${intent}    ${intent}
    ELSE IF    $intent == 'risk'
        IF    $previous == 'no_topic'    RETURN    ${previous}    clarify
        RETURN    ${previous}    ${previous}_risk
    ELSE IF    $intent == 'off_topic'
        RETURN    ${previous}    fallback
    END
    Fail    Unknown test intent: ${intent}

Reply Should Meet Rubric
    [Documentation]    Match two independent criteria; the error names the missing part of the reply.
    [Arguments]    ${reply}    ${rubric}
    Should Match Regexp    ${reply}    ${SUBJECT}[${rubric}]    msg=${rubric}: missing subject
    Should Match Regexp    ${reply}    ${CONCEPT}[${rubric}]    msg=${rubric}: missing concept
    IF    $rubric.endswith('_risk')
        Should Not Match Regexp    ${reply}    (?i)\\b(?:cannot|can't|never) (?:fall|lose|drop|decline)\\b
        ...    msg=${rubric}: contradicts loss risk
    END
