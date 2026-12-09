#!/usr/bin/env bash

# as we're tracking the totals in the middle of a pipeline we can't directly modify
# variables in this outer shell, so we use a temporary working file
export totals_file="$(mktemp)"
echo "0 0 0 0 0 0" > $totals_file

kubectl get -A vpa -o json | jq -r '
	.items[]
	| .metadata.name as $name
	| .metadata.namespace as $namespace
	| .status.recommendation.containerRecommendations[]
	| [
		"\($namespace) \($name) \(.containerName)",
		"\(.target.cpu) \(.target.memory)",
		"\(.lowerBound.cpu) \(.lowerBound.memory)",
		"\(.upperBound.cpu) \(.upperBound.memory)"
	] | join(" ")
' | while read name namespace container target_cpu target_mem lower_cpu lower_mem upper_cpu upper_mem ; do
	# extract raw cpu for use in totals
	raw_target_cpu="$(if [[ "$target_cpu" = *m ]]; then
		echo "${target_cpu%%m}"
	else
		echo "$(( target_cpu * 1000 ))"
	fi)"
	raw_lower_cpu="$(if [[ "$lower_cpu" = *m ]]; then
		echo "${lower_cpu%%m}"
	else
		echo "$(( lower_cpu * 1000 ))"
	fi)"
	raw_upper_cpu="$(if [[ "$upper_cpu" = *m ]]; then
		echo "${upper_cpu%%m}"
	else
		echo "$(( upper_cpu * 1000 ))"
	fi)"

	# extract raw memory for use (all in totals, target in sorting) - converted similarly to below
	raw_target_mem="$(echo $target_mem | numfmt --from=iec-i)"
	raw_lower_mem="$(echo $lower_mem | numfmt --from=iec-i)"
	raw_upper_mem="$(echo $upper_mem | numfmt --from=iec-i)"

	# increase totals
	read total_target_cpu total_target_mem total_lower_cpu total_lower_mem total_upper_cpu total_upper_mem < $totals_file
	total_target_cpu=$(( $total_target_cpu + $raw_target_cpu ))
	total_target_mem=$(( $total_target_mem + $raw_target_mem ))
	total_lower_cpu=$(( $total_lower_cpu + $raw_lower_cpu ))
	total_lower_mem=$(( $total_lower_mem + $raw_lower_mem ))
	total_upper_cpu=$(( $total_upper_cpu + $raw_upper_cpu ))
	total_upper_mem=$(( $total_upper_mem + $raw_upper_mem ))
	echo "$total_target_cpu $total_target_mem $total_lower_cpu $total_lower_mem $total_upper_cpu $total_upper_mem" > $totals_file

	# ensure memory is presented in IEC format whether or not it was returned that way
	# (returned values are as precise as necessary, so usually have no unit, but can
	# if they're an exact unit amount - i.e., 1024 bytes)
	target_mem="$(echo $target_mem | numfmt --from=iec-i --to=iec-i)"
	lower_mem="$(echo $lower_mem | numfmt --from=iec-i --to=iec-i)"
	upper_mem="$(echo $upper_mem | numfmt --from=iec-i --to=iec-i)"

	# print the line with normalized memory plus the sort field
	echo "$name $namespace $container $target_cpu $target_mem $lower_cpu $lower_mem $upper_cpu $upper_mem $raw_target_mem"
done \
| sort -n -k 10 \
| while read name namespace container target_cpu target_mem lower_cpu lower_mem upper_cpu upper_mem _dummy ; do
	# finally, pretty-print all fields except sort key
	printf "$namespace $name $container\n"
	printf "\tTarget: cpu $target_cpu, memory $target_mem\n"
	printf "\tLower bound: cpu $lower_cpu, memory $lower_mem\n"
	printf "\tUpper bound: cpu $upper_cpu, memory $upper_mem\n\n"
done

# retrieve totals from working file and then delete it
read total_target_cpu total_target_mem total_lower_cpu total_lower_mem total_upper_cpu total_upper_mem < $totals_file
rm $totals_file

# format cpu totals
if [[ $total_target_cpu -gt 999 ]]; then
	total_target_cpu="$(echo "scale=2; $total_target_cpu / 1000" | bc)"
else
	total_target_cpu="${total_target_cpu}m"
fi
if [[ $total_lower_cpu -gt 999 ]]; then
	total_lower_cpu="$(echo "scale=2; $total_lower_cpu / 1000" | bc)"
else
	total_lower_cpu="${total_lower_cpu}m"
fi
if [[ $total_upper_cpu -gt 999 ]]; then
	total_upper_cpu="$(echo "scale=2; $total_upper_cpu / 1000" | bc)"
else
	total_upper_cpu="${total_upper_cpu}m"
fi

# format memory totals
total_target_mem="$(echo $total_target_mem | numfmt --to=iec-i)"
total_lower_mem="$(echo $total_lower_mem | numfmt --to=iec-i)"
total_upper_mem="$(echo $total_upper_mem | numfmt --to=iec-i)"

# print totals
printf "\nTotals over all containers\n"
	printf "\tTarget: cpu $total_target_cpu, memory $total_target_mem\n"
	printf "\tLower bound: cpu $total_lower_cpu, memory $total_lower_mem\n"
	printf "\tUpper bound: cpu $total_upper_cpu, memory $total_upper_mem\n"
