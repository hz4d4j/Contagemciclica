import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { Router } from 'express';
import { getPool, sql } from '../db.js';

const router = Router();

router.get('/available', (_req, res) => {
  res.json({ enabled: /^[a-f0-9]{64}$/.test(process.env.BOLT_SCHEDULE_IMPORT_SHA256 ?? '') });
});

router.post('/', async (req, res, next) => {
  const allowedHash = process.env.BOLT_SCHEDULE_IMPORT_SHA256 ?? '';
  const { contents } = req.body ?? {};
  if (!/^[a-f0-9]{64}$/.test(allowedHash)) {
    return res.status(403).json({ error: 'Importação de programação indisponível.' });
  }
  if (typeof contents !== 'string' || createHash('sha256').update(contents).digest('hex') !== allowedHash) {
    return res.status(400).json({ error: 'O arquivo não corresponde à exportação autorizada para esta carga.' });
  }

  let transaction;
  try {
    const { source, historyCopies, replaceFrom, expectedPending } = JSON.parse(contents);
    const statement = await readFile(new URL('./import-bolt-schedule.sql', import.meta.url), 'utf8');
    transaction = new sql.Transaction(await getPool());
    await transaction.begin(sql.ISOLATION_LEVEL.SERIALIZABLE);
    const request = transaction.request()
      .input('hash', sql.Char(64), allowedHash)
      .input('payload', sql.NVarChar(sql.MAX), JSON.stringify(source))
      .input('copies', sql.NVarChar(sql.MAX), JSON.stringify(historyCopies))
      .input('replace_from', sql.VarChar(10), replaceFrom)
      .input('expected_pending', sql.Int, expectedPending)
      .input('base_count', sql.Int, source.bases.length)
      .input('item_count', sql.Int, source.items.length)
      .input('plan_count', sql.Int, source.plans.length)
      .input('result_count', sql.Int, source.results.length)
      .input('copy_count', sql.Int, historyCopies.length);
    const { recordset } = await request.query(statement);
    await transaction.commit();
    return res.json(recordset[0]);
  } catch (error) {
    await transaction?.rollback().catch(() => {});
    if (error.number >= 50000 && error.number <= 50005) {
      return res.status(409).json({ error: error.message });
    }
    return next(error);
  }
});

export default router;
