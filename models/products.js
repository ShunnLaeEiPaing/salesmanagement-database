const { query } = require('../database');
const { EMPTY_RESULT_ERROR, SQL_ERROR_CODE, UNIQUE_VIOLATION_ERROR } = require('../errors');
const { PrismaClient, Prisma } = require('@prisma/client');
const prisma = new PrismaClient();

module.exports.retrieveById = function retrieveById(productId) {
    const sql = `SELECT * FROM product WHERE id= $1`;
    return query(sql, [productId]).then(function (result) {
        const rows = result.rows;

        if (rows.length === 0) {
            throw new EMPTY_RESULT_ERROR(`Product ${productId} not found!`);
        }

        return rows[0];
    });
};

module.exports.retrieveAll = function retrieveAll() {
    const sql = `SELECT * FROM product`;
    return query(sql).then(function (result) {
        return result.rows;
    });
};


module.exports.prodRecommendation = function productRecommendation(productType) {
    // Helper function to normalize product type
    function denormalizeType(type) {
        return type.replace(/-/g, ' '); // Convert hyphens back to spaces
    }

    // Denormalize input productType
    const denormalizedProductType = productType ? denormalizeType(productType) : null;

    return prisma.product.findMany({
        where: {
            // Adjust query to match the denormalized productType
            ...(denormalizedProductType && {
                productType: {
                    // Match case-insensitively
                    equals: denormalizedProductType,
                    mode: 'insensitive' // Ensure case-insensitive search
                }
            })
        },
        select: {
            id: true,
            name: true,
            description: true,
            unitPrice: true,
            stockQuantity: true,
            country: true,
            productType: true,
            imageUrl: true,
            manufacturedOn: true,
            review: {
                select: {
                    rating: true
                }
            }
        }
    })
    .then(products => {
        if (products.length === 0) {
            return { error: `No products found for type: ${productType}` };
        }
        // Calculate average rating for each product
        return products.map(product => {
            const ratings = product.review.map(review => review.rating || 0);
            const averageRating = ratings.length > 0 ? (ratings.reduce((acc, curr) => acc + curr, 0) / ratings.length) : 0;
            return { ...product, averageRating };
        });
    })
    .then(productsWithAverageRating => {
        // Filter products with average rating >= 4
        return productsWithAverageRating.filter(product => product.averageRating >= 4);
    })
    .catch(error => {
        console.error("Error fetching recommended products:", error);
        throw error; // Rethrow error to propagate it
    });
};
