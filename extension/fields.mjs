export const GREENHOUSE_FIELDS = {
  firstName: ["#first_name", "input[autocomplete='given-name']"],
  lastName: ["#last_name", "input[autocomplete='family-name']"],
  preferredName: ["#preferred_name"],
  email: ["#email", "input[type='email']", "input[autocomplete='email']"],
  phone: ["#phone", "input[type='tel']", "input[autocomplete='tel']"],
  linkedIn: ["input[id*='linkedin' i]", "input[aria-label*='LinkedIn' i]"],
  website: ["input[id*='website' i]", "input[aria-label*='Website' i]"]
};
