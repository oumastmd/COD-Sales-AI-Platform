// The fake WhatsApp Cloud API (Graph) for the local stack: accepts the messages the shop sends and serves test media.
//   node scripts/fake-graph.ts           listens on 127.0.0.1:4010 (token: local-token)
import { startFakeGraph } from '../test/fake-meta/graph-server.ts';

const graph = await startFakeGraph(process.env.FAKE_GRAPH_TOKEN ?? 'local-token', Number(process.env.FAKE_GRAPH_PORT ?? 4010));
console.log(`fake Graph API on ${graph.baseUrl}`);
process.on('SIGTERM', () => void graph.close().then(() => process.exit(0)));
process.on('SIGINT', () => void graph.close().then(() => process.exit(0)));
