-- Mini-framework de testes: registra casos, mede falhas e devolve o resumo.
local Harness = {}

local results = { passed = 0, failed = 0, failures = {} }

function Harness.describe(name, body)
	print(`\n{name}`)
	body()
end

function Harness.it(name, body)
	local success, message = xpcall(body, function(err)
		return `{err}\n{debug.traceback()}`
	end)
	if success then
		results.passed += 1
		print(`  ok     {name}`)
	else
		results.failed += 1
		table.insert(results.failures, name)
		print(`  FALHA  {name}\n         {message}`)
	end
end

function Harness.equal(actual, expected, context)
	if actual ~= expected then
		error(`{context or "valor"}: esperado {expected}, veio {actual}`, 2)
	end
end

function Harness.near(actual, expected, tolerance, context)
	if math.abs(actual - expected) > tolerance then
		error(`{context or "valor"}: esperado {expected} ± {tolerance}, veio {actual}`, 2)
	end
end

function Harness.truthy(value, context)
	if not value then
		error(`{context or "condição"} deveria ser verdadeira`, 2)
	end
end

function Harness.results()
	return results
end

return Harness
