const { query } = require('../database');
const { EMPTY_RESULT_ERROR, SQL_ERROR_CODE, UNIQUE_VIOLATION_ERROR } = require('../errors');

const { PrismaClient, Prisma } = require('@prisma/client');
const prisma = new PrismaClient();

module.exports.retrieveAll = function retrieveAll(memberId) {
    let params = [];
    let sql = `SELECT * FROM sale_order_item s JOIN sale_order o ON s.sale_order_id=o.id JOIN product p ON s.product_id=p.id JOIN member m ON o.member_id=m.id`;
    if (memberId) {
        sql += ` WHERE o.member_id = $1`
        params.push(memberId);
    }
    return query(sql, params).then(function (result) {
        const rows = result.rows;

        if (rows.length === 0) {
            throw new EMPTY_RESULT_ERROR(`Sale Order not found!`);
        }

        return rows;
    });
};

module.exports.filterItems = async function filterItems(filterOptions) {
    const where = {};

    function parseDate(dateStr, isEndOfDay = false) {
        const [month, day, year] = dateStr.split('/').map(Number);
        const date = new Date(year, month - 1, day);

        if (isEndOfDay) {
          date.setHours(23, 59, 59, 999);
        }

        return date.toISOString();
    }

    // Filter by order status (array of statuses)
    if (Array.isArray(filterOptions.status) && filterOptions.status.length > 0) {
        where.saleOrder = { status: { in: filterOptions.status } };
    }

    // Filter by minimum and maximum order date
    if (filterOptions.minOrderDatetime || filterOptions.maxOrderDatetime) {
        where.saleOrder = where.saleOrder || {};
        where.saleOrder.orderDatetime = {};

        if (filterOptions.minOrderDatetime) {
            const minOrderDatetimeISO = parseDate(filterOptions.minOrderDatetime);
            where.saleOrder.orderDatetime.gte = minOrderDatetimeISO;
        }

        if (filterOptions.maxOrderDatetime) {
            const maxOrderDatetimeISO = parseDate(filterOptions.maxOrderDatetime, true); // End of day
            where.saleOrder.orderDatetime.lte = maxOrderDatetimeISO;
        }
    }

    // Filter by item quantity range
    if (filterOptions.minQuantity || filterOptions.maxQuantity) {
        where.quantity = {};
        if (filterOptions.minQuantity) {
            where.quantity.gte = parseInt(filterOptions.minQuantity, 10);
        }
        if (filterOptions.maxQuantity) {
            where.quantity.lte = parseInt(filterOptions.maxQuantity, 10);
        }
    }

    // Filter by product description
    if (filterOptions.searchProductDescription) {
        where.product = { description: { contains: filterOptions.searchProductDescription, mode: 'insensitive' } };
    }

    // Filter by unit price range
    if (filterOptions.minUnitPrice || filterOptions.maxUnitPrice) {
        where.product = where.product || {};
        where.product.unitPrice = {};
        if (filterOptions.minUnitPrice) {
            where.product.unitPrice.gte = parseInt(filterOptions.minUnitPrice);
        }
        if (filterOptions.maxUnitPrice) {
            where.product.unitPrice.lte = parseInt(filterOptions.maxUnitPrice);
        }
    }

    // Filter by member name
    if (filterOptions.username) {
        where.saleOrder = where.saleOrder || {};
        where.saleOrder.member = { username: { contains: filterOptions.username, mode: 'insensitive' } };
    }

    // Filter by member's date of birth range
    if (filterOptions.minDob || filterOptions.maxDob) {
        where.saleOrder = where.saleOrder || {};
        where.saleOrder.member = where.saleOrder.member || {};
        where.saleOrder.member.dob = {};

        if (filterOptions.minDob) {
            const minDobISO = parseDate(filterOptions.minDob);
            where.saleOrder.member.dob.gte = minDobISO;
        }

        if (filterOptions.maxDob) {
            const maxDobISO = parseDate(filterOptions.maxDob, true); // End of day
            where.saleOrder.member.dob.lte = maxDobISO;
        }
    }
    const sortOrder = filterOptions.sortOrder === 'desc' ? 'desc' : 'asc';

    console.log('Filter Criteria:', JSON.stringify(where, null, 2)); // Debugging output

    try {
        const result = await prisma.saleOrderItem.findMany({
            where,
            orderBy: {
                saleOrder: {
                    orderDatetime: sortOrder, // Sort by orderDatetime
                }
            },
            include: {
                saleOrder: {
                    include: {
                        member: true,  // This includes the related `member` for each `saleOrder`
                    },
                },
                product: true,  // This includes the related `product` for each `saleOrderItem`
            },
        });
        return result;
    } catch (error) {
        console.error(error);
        throw error;
    }
};









