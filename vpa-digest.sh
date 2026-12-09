#!/usr/bin/env bash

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
	# extract raw target memory for use as a sort field - converted similarly to below
	raw_target_mem="$(echo $target_mem | numfmt --from=iec-i)"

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
