Feature: Cycle insights and predictions
  As a user
  I want transparent, on-device statistics about my cycle
  So that I can see predictions and understand exactly what they're based on

  Background:
    Given the user has completed onboarding

  Scenario: No prediction is shown with no cycle history
    Given the user has never logged a period start
    When the user views insights
    Then the app shows "not enough data yet" instead of a prediction
    And no fabricated estimate is shown

  Scenario: First-ever cycle has no prior-cycle average to draw on
    Given the user has logged exactly one period start and no prior cycle
    When the user views insights
    Then average cycle length is not shown
    And the app explains that a second cycle is needed to estimate cycle length

  # The window and the luteal phase length are fixed for now. Making them
  # user settings is tracked in issue #37.
  Scenario: Average cycle length is computed from the last 6 cycles
    Given the user has logged period start dates for at least 2 complete cycles
    When the user views insights
    Then the average cycle length is the mean of the last 6 complete cycle lengths, or of all of them if there are fewer than 6
    And the insight says how many cycles it is based on

  Scenario: Cycle length variability is shown alongside the average
    Given the user has logged period start dates for at least 3 complete cycles
    When the user views insights
    Then a variability measure (e.g. standard deviation or min-max range) is shown next to the average
    And the app does not present the average alone as if cycles were perfectly regular

  Scenario: Predicted next period uses average cycle length from the last logged start
    Given the user's average cycle length is 28 days
    And the user's last logged period start was 14 days ago
    When the user views insights
    Then the predicted next period start is 14 days from today
    And the prediction is labeled as an estimate

  Scenario: Predicted fertile window uses an average luteal phase length assumption
    Given the user's predicted next period start is known
    When the user views insights
    Then ovulation is estimated as 14 days before the predicted next period start
    And the predicted fertile window is the 5 days before that estimated ovulation day plus the day itself
    And the fertile window is labeled as an estimate
    And the caveat states the 14-day assumption, its real-world range, and links to its sources (see citations.feature)

  Scenario: Irregular cycles still produce an average, clearly caveated
    Given the user's last 3 cycle lengths vary by more than 7 days from each other
    When the user views insights
    Then an average and variability are still shown
    And the app indicates the cycles are irregular rather than presenting false precision

  Scenario: Gaps in logging do not silently corrupt cycle length calculation
    Given the user logged a period start, then logged nothing for 10 days, then logged a new period start
    When the user views insights
    Then the gap is treated as a single cycle length equal to the days between the two period starts
    And no days are fabricated to fill the gap

  # The 8-day rule (issue #160, log.feature) moved averages and predictions
  # for people who log only some days of a period. The note is worked out
  # from the log, not stored, so it goes away once those periods are filled
  # in or are older than the cycles the average uses.
  #
  # UNVERIFIED (TODO): the wording and placement of this note still need a
  # maintainer's agreement.
  @unverified
  Scenario: People whose cycles are affected are told how part-logged periods count
    Given one of the periods behind the average has flow on day 1 and day 5 and nothing in between
    When the user views insights
    Then a note titled "Part-logged periods now count as one" is shown above the statistics
    And it says earlier versions could count such a period as two, so the average and predictions may have changed
    And "How this works" opens "How estimates work"

  @unverified
  Scenario: The note still shows when only one period is left
    Given the only period logged has flow on day 1 and day 5 and nothing in between
    When the user views insights
    Then "One cycle logged" is shown
    And the note about part-logged periods is shown with it

  @unverified
  Scenario: Nobody else sees the note
    Given every period behind the average was logged without a gap of two or more days
    When the user views insights
    Then no note about part-logged periods is shown

  Scenario Outline: Cycle math handles date and timezone edge cases
    Given a period start on "<start_date>" and the next period start on "<next_start_date>"
    When cycle length is computed
    Then the result is <expected_days> days
    And the result is unaffected by daylight saving time transitions

    Examples:
      | start_date | next_start_date | expected_days |
      | 2026-03-01 | 2026-03-29       | 28             |
      | 2026-03-08 | 2026-04-05       | 28             |
      | 2026-11-01 | 2026-11-29       | 28             |

  Scenario: Insights recompute live, nothing is stored redundantly
    Given the user edits a past period start date
    When the user returns to insights
    Then the average, variability, and predictions reflect the edited date immediately
    And no separate cached "insights" row needed to be manually updated
