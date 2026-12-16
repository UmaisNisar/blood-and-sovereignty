class_name LoyaltyRuleTable
extends Resource
## The loyalty rule table (TDD §10; M10 plan E4). Content; LoyaltyRules reads it.

const PATH := "res://content/roster/loyalty_rules.tres"

@export var rules: Array[LoyaltyRuleData] = []
